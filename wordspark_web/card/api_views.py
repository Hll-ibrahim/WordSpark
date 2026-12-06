from rest_framework.decorators import action
from rest_framework import viewsets
from rest_framework.permissions import IsAuthenticated
from django.db.models import Count, Q, Exists, OuterRef, Value, BooleanField
from .permissions import IsDeckOwner, IsOwnerOrReadOnly
from rest_framework import status
from django.utils import timezone
from rest_framework.parsers import MultiPartParser, FormParser, JSONParser
from rest_framework.views import APIView
from django.db.models import F
from .models import Card, Category, Deck,Quiz,QuizAnswer, QuizQuestion
import random
from rest_framework.response import Response
from .serializers import (
    CategorySerializer,
    DeckListSerializer,
    DeckDetailSerializer,
    CardSerializer,
    QuizSerializer,
    QuizQuestionSerializer,
)
from django.utils import timezone
from datetime import timedelta
from django.core.exceptions import PermissionDenied
from activity.models import FavoriteDeck, FavoriteCard, UserCardProgress, LearningActivity, StudySession
from users.models import UserSettings

class CategoryViewSet(viewsets.ModelViewSet):
    queryset = Category.objects.all()
    serializer_class = CategorySerializer
    permission_classes = [IsAuthenticated]

class DeckViewSet(viewsets.ModelViewSet):
    permission_classes = [IsAuthenticated, IsOwnerOrReadOnly]

    def get_serializer_class(self):
        if self.action == 'retrieve':
            return DeckDetailSerializer
        return DeckListSerializer

    def get_queryset(self):
        user = self.request.user
        return (
            Deck.objects.filter(
                Q(visibility='public') | Q(creator=user)
            )
            .annotate(
                card_count=Count('cards', distinct=True),
                is_favorited=Exists(
                    FavoriteDeck.objects.filter(
                        user=user,
                        deck=OuterRef('pk')
                    )
                )
            )
            .select_related('category', 'creator')
            .distinct()
        )

    def perform_create(self, serializer):
        serializer.save(creator=self.request.user)

    @action(detail=True, methods=['post'], permission_classes=[IsAuthenticated])
    def favorite(self, request, pk=None):
        deck = self.get_object()
        favorite, created = FavoriteDeck.objects.get_or_create(user=request.user, deck=deck)

        if not created:
            favorite.delete()
            is_favorited = False
        else:
            is_favorited = True

        return Response({
            'deck_id': deck.id,
            'is_favorited': is_favorited
        })

class CardViewSet(viewsets.ModelViewSet):
    serializer_class = CardSerializer
    permission_classes = [IsAuthenticated, IsDeckOwner]

    def get_queryset(self):
        user = self.request.user
        return (
            Card.objects.filter(
                Q(deck__visibility='public') | Q(deck__creator=user)
            )
            .annotate(
                is_favorited=Exists(
                    FavoriteCard.objects.filter(
                        user=user,
                        card=OuterRef('pk')
                    )
                )
            )
            .select_related('deck')
            .distinct()
        )

    def perform_create(self, serializer):
        deck = serializer.validated_data.get('deck')
        if not deck:
            raise PermissionDenied('deck gönderilmedi.')
        if deck.creator_id != self.request.user.id:
            raise PermissionDenied("Bu desteye kart ekleme yetkiniz yok.")
        serializer.save()

    def perform_update(self, serializer):
        deck = serializer.validated_data.get('deck')
        if deck and deck.creator_id != self.request.user.id:
            raise PermissionDenied("Kartı başka bir kullanıcının destesine taşıyamazsınız.")
        serializer.save()
        
    @action(detail=True, methods=['post'], url_path='review')
    def review(self, request, pk=None):
        card = self.get_object()
        is_known = request.data.get('is_known')

        if not isinstance(is_known, bool):
            return Response({'detail': 'is_known parametresi boolean (true/false) olmalıdır.'}, status=status.HTTP_400_BAD_REQUEST)

        progress, created = UserCardProgress.objects.get_or_create(user=request.user, card=card)
        now = timezone.now()
        progress.repetition_count += 1
        progress.last_studied_at = now

        if is_known:
            progress.repetition_level = min(progress.repetition_level + 1, 4)
            intervals = {1: 1, 2: 3, 3: 7, 4: 30}
            days = intervals[progress.repetition_level]
            progress.next_review_at = now + timedelta(days=days)
        else:
            progress.repetition_level = 0
            progress.next_review_at = now

        progress.save()

        return Response({
            'card_id': card.id,
            'is_known': is_known,
            'repetition_level': progress.repetition_level,
            'next_review_at': progress.next_review_at,
        }, status=status.HTTP_200_OK)

    @action(detail=True, methods=['post'], permission_classes=[IsAuthenticated])
    def favorite(self, request, pk=None):
        card = self.get_object()
        favorite = FavoriteCard.objects.filter(user=request.user, card=card)
        
        if favorite.exists():
            favorite.delete()
            is_favorited = False
        else:
            FavoriteCard.objects.create(user=request.user, card=card)
            is_favorited = True

        return Response({'card_id': card.id, 'is_favorited': is_favorited}, status=status.HTTP_200_OK)


class QuizViewSet(viewsets.ModelViewSet):
    serializer_class = QuizSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        return Quiz.objects.filter(user=self.request.user)

    def perform_create(self, serializer):
        serializer.save(user=self.request.user)

    @action(detail=False, methods=['post'], url_path='start-quiz')
    def start_quiz(self, request):
        # 1. Hangi desteden quiz başlatılacak?
        deck_id = request.query_params.get('deck_id') or request.data.get('deck_id')
        
        if not deck_id:
            return Response({"detail": "deck_id belirtilmek zorunda."}, status=status.HTTP_400_BAD_REQUEST)
            
        deck = Deck.objects.filter(
            Q(visibility='public') | Q(creator=request.user),
            id=deck_id
        ).first()
        
        if not deck:
            return Response({"detail": "Deste bulunamadı."}, status=status.HTTP_404_NOT_FOUND)
            
        # 2. Destenin kartlarını çek
        cards = list(Card.objects.filter(deck=deck))
        if not cards:
            return Response(
                {"detail": "Bu destede hiç kart yok. Lütfen önce kart ekleyin."}, 
                status=status.HTTP_400_BAD_REQUEST
            )
            
        # 3. Ana Quiz kaydını oluştur
        quiz = Quiz.objects.create(
            user=request.user,
            deck=deck,
            total_questions=len(cards)
        )
        
        # 4. Şıkları oluşturmak için tüm cevapları bir listeye topla
        all_answers = [card.back for card in cards]
        
        questions_to_create = []
        for card in cards:
            correct_answer = card.back
            options = [correct_answer]
            
            # Yanlış cevapları seç
            wrong_answers = [ans for ans in all_answers if ans != correct_answer]
            
            # En fazla 3 tane yanlış şık seç (eğer destede az kart varsa olanı kadar alır)
            num_wrong_to_pick = min(3, len(wrong_answers))
            if num_wrong_to_pick > 0:
                selected_wrong = random.sample(wrong_answers, num_wrong_to_pick)
                options.extend(selected_wrong)
                
            # Şıkların yerini rastgele karıştır
            random.shuffle(options) 
            
            # Soruyu veritabanına yazılmak üzere listeye ekle
            questions_to_create.append(QuizQuestion(
                quiz=quiz,
                card=card,
                question_text=card.front,
                correct_answer=correct_answer,
                options=options
            ))
            
        # 5. Tüm soruları tek seferde veritabanına kaydet (Performans için bulk_create)
        QuizQuestion.objects.bulk_create(questions_to_create)
        
        # 6. Oluşturulan quizi, soruları ve şıklarıyla birlikte JSON olarak dön
        serializer = self.get_serializer(quiz)
        return Response(serializer.data, status=status.HTTP_201_CREATED)
    
    
    @action(detail=True, methods=['post'], url_path='submit')
    def submit_quiz(self, request, pk=None):
        quiz = self.get_object()
        
        if quiz.completed_at:
            return Response({"detail": "Bu quiz zaten tamamlanmış."}, status=status.HTTP_400_BAD_REQUEST)

        # Mobilden gelen cevaplar listesi. Format: [{"question_id": 1, "user_answer": "Widget"}, ...]
        answers_data = request.data.get('answers', [])

        answers_to_create = []
        for ans in answers_data:
            question = QuizQuestion.objects.filter(id=ans.get('question_id'), quiz=quiz).first()
            if not question:
                continue
                
            user_answer = ans.get('user_answer')
            is_correct = (user_answer == question.correct_answer)
            
            answers_to_create.append(QuizAnswer(
                quiz=quiz,
                question=question,
                user_answer=user_answer,
                is_correct=is_correct
            ))

        # Tüm cevapları tek seferde kaydet
        if answers_to_create:
            QuizAnswer.objects.bulk_create(answers_to_create)

        # Quizi tamamlandı olarak işaretle
        quiz.completed_at = timezone.now()
        quiz.save()

        # Sonuçları hesapla ve dön
        correct_count = sum(1 for a in answers_to_create if a.is_correct)
        total = quiz.total_questions

        return Response({
            "detail": "Quiz tamamlandı.",
            "correct": correct_count,
            "wrong": total - correct_count,
            "total": total,
            "success_rate": round((correct_count / total) * 100, 2) if total > 0 else 0
        }, status=status.HTTP_200_OK)
        
        
    @action(detail=True, methods=['post'], url_path='answer')
    def answer(self, request, pk=None):
        quiz = self.get_object()
        question_id = request.data.get('question_id')
        user_answer = request.data.get('user_answer')

        if not question_id or user_answer is None:
            return Response({'detail': 'question_id and user_answer are required.'}, status=status.HTTP_400_BAD_REQUEST)

        try:
            question = quiz.questions.get(id=question_id)
        except QuizQuestion.DoesNotExist:
            return Response({'detail': 'Question not found in this quiz.'}, status=status.HTTP_404_NOT_FOUND)

        if QuizAnswer.objects.filter(quiz=quiz, question=question).exists():
            return Response({'detail': 'This question has already been answered.'}, status=status.HTTP_400_BAD_REQUEST)

        is_correct = (user_answer.strip().lower() == question.correct_answer.strip().lower())
        answer = QuizAnswer.objects.create(quiz=quiz, question=question, user_answer=user_answer, is_correct=is_correct)

        return Response({
            'question_id': question.id,
            'user_answer': user_answer,
            'correct_answer': question.correct_answer,
            'is_correct': is_correct,
            'answer_id': answer.id,
        }, status=status.HTTP_201_CREATED)
        
    @action(detail=True, methods=['post'], url_path='complete')
    def complete(self, request, pk=None):
        quiz = self.get_object()

        if quiz.completed_at is not None:
            return Response({'detail': 'Quiz is already completed.'}, status=status.HTTP_400_BAD_REQUEST)

        answered_count = QuizAnswer.objects.filter(quiz=quiz).count()
        if answered_count < quiz.total_questions:
            return Response({
                'detail': 'All questions must be answered before completing the quiz.',
                'answered_count': answered_count,
                'total_questions': quiz.total_questions,
            }, status=status.HTTP_400_BAD_REQUEST)

        correct_count = QuizAnswer.objects.filter(quiz=quiz, is_correct=True).count()
        total_questions = quiz.total_questions
        wrong_count = total_questions - correct_count
        success_rate = ((correct_count / total_questions) * 100 if total_questions > 0 else 0)
        completion_time = timezone.now()

        quiz.completed_at = completion_time
        quiz.save(update_fields=['completed_at'])

        # Activity kaydı at
        LearningActivity.objects.create(
            user=request.user,
            activity_type='quiz_completed',
            deck=quiz.deck,
            details={
                'quiz_id': quiz.id,
                'total_questions': total_questions,
                'correct_count': correct_count,
                'wrong_count': wrong_count,
                'success_rate': round(success_rate, 2),
            }
        )

        return Response({
            'quiz_id': quiz.id,
            'total_questions': total_questions,
            'correct_count': correct_count,
            'wrong_count': wrong_count,
            'success_rate': round(success_rate, 2),
            'completed_at': quiz.completed_at,
        }, status=status.HTTP_200_OK)
        
class DashboardAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        user = request.user
        first_name = user.first_name
        username = user.username  
        
        learned_card_count = UserCardProgress.objects.filter(user=user, repetition_level__gt=0).values('card_id').distinct().count()
        
        completed_deck_count = Deck.objects.filter(cards__isnull=False).annotate(
            total_cards=Count('cards', distinct=True),
            learned_cards=Count(
                'cards',
                filter=Q(cards__user_progress__user=user, cards__user_progress__repetition_level__gt=0),
                distinct=True
            )
        ).filter(learned_cards=F('total_cards')).count()
        
        completed_quizzes = Quiz.objects.filter(user=user, completed_at__isnull=False).annotate(
            correct_count=Count('answers', filter=Q(answers__is_correct=True), distinct=True)
        )

        quiz_scores = []
        for quiz in completed_quizzes:
            if quiz.total_questions > 0:
                score = (quiz.correct_count / quiz.total_questions) * 100
                quiz_scores.append(score)

        average_quiz_success = sum(quiz_scores) / len(quiz_scores) if quiz_scores else 0
        
        recent_activity_queryset = LearningActivity.objects.filter(user=user, deck__isnull=False).order_by('-activity_at')
        recent_activity_list = list(recent_activity_queryset[:20])

        recent_deck_ids = []
        for activity in recent_activity_list:
            if activity.deck_id not in recent_deck_ids:
                recent_deck_ids.append(activity.deck_id)

        continue_deck = None
        if recent_deck_ids:
            candidate_decks = Deck.objects.filter(
                id__in=recent_deck_ids,
                is_active=True
            ).annotate(
                total_cards=Count('cards', distinct=True),
                learned_cards=Count(
                    'cards',
                    filter=Q(cards__user_progress__user=user, cards__user_progress__repetition_level__gt=0),
                    distinct=True
                )
            )

            candidate_map = {deck.id: deck for deck in candidate_decks}

            for deck_id in recent_deck_ids:
                deck = candidate_map.get(deck_id)
                if not deck:
                    continue

                if deck.total_cards > 0 and deck.learned_cards < deck.total_cards:
                    completion_percentage = (deck.learned_cards / deck.total_cards) * 100
                    continue_deck = {
                        'id': deck.id,
                        'title': deck.title,
                        'difficulty_level': deck.difficulty_level,
                        'total_cards': deck.total_cards,
                        'completion_percentage': round(completion_percentage, 2),
                    }
                    break

        popular_decks_queryset = Deck.objects.filter(visibility='public').annotate(
            card_count=Count('cards', distinct=True),
            favorite_count=Count('favorited_by', distinct=True)
        ).order_by('-favorite_count', '-created_at')[:5]

        popular_decks = [
            {
                'id': deck.id,
                'title': deck.title,
                'card_count': deck.card_count,
                'difficulty_level': deck.difficulty_level,
            }
            for deck in popular_decks_queryset
        ]

        activity_messages = {
            'deck_completed': 'Deste tamamlandı',
            'quiz_completed': 'Quiz tamamlandı',
            'cards_learned': 'Kartlar öğrenildi',
        }

        recent_activities_queryset = LearningActivity.objects.filter(user=user).select_related('deck').order_by('-activity_at')[:5]
        recent_activities = []

        for activity in recent_activities_queryset:
            base_message = activity_messages.get(activity.activity_type, 'Aktivite gerçekleştirildi')
            
            if activity.activity_type == 'quiz_completed' and activity.details:
                success_rate = activity.details.get('success_rate')
                if success_rate is not None:
                    deck_name = activity.deck.title if activity.deck else "Quiz"
                    base_message = f"{deck_name} %{int(success_rate)} başarı"

            recent_activities.append({
                'activity_type': activity.activity_type,
                'message': base_message,
                'deck_id': activity.deck_id,
                'deck_title': activity.deck.title if activity.deck else None,
                'activity_at': activity.activity_at,
            })

        return Response({
            'user': {
                'first_name': first_name,
                'username': username,
                'profile_image': request.user.profile_image.url if request.user.profile_image else None
            },
            'statistics': {
                'completed_decks': completed_deck_count,
                'learned_cards': learned_card_count,
                'average_quiz_success': round(average_quiz_success, 2),
            },
            'continue_learning': continue_deck,
            'popular_decks': popular_decks,
            'recent_activities': recent_activities,
        })
class UserProfileAPIView(APIView):
    permission_classes = [IsAuthenticated]
    parser_classes = [MultiPartParser, FormParser, JSONParser]

    def get(self, request):
        user = request.user
        settings, created = UserSettings.objects.get_or_create(user=user)

        return Response({
            'username': user.username,
            'email': user.email,
            'first_name': user.first_name,
            'last_name': user.last_name,
            'profile_image': user.profile_image.url if user.profile_image else None,
            
            'theme': settings.theme,
            'study_reminders': settings.study_reminders,
            'quiz_notifications': settings.quiz_notifications,
            'auto_card_transition': settings.auto_card_transition,
            'transition_duration': settings.transition_duration,
            'shuffle_cards': settings.shuffle_cards,
            'sound_effects': settings.sound_effects,
            'pronunciations': settings.pronunciations,
        }, status=status.HTTP_200_OK)

    def put(self, request):
        user = request.user
        settings, created = UserSettings.objects.get_or_create(user=user)
        
        user.username = request.data.get('username', user.username)
        user.first_name = request.data.get('first_name', user.first_name)
        user.last_name = request.data.get('last_name', user.last_name)
        
        # RESİM GÜNCELLEME İŞLEMİ
        if 'profile_image' in request.FILES:
            user.profile_image = request.FILES['profile_image']
            
        user.save()

        # 2. USER SETTINGS TABLOSU GÜNCELLEMELERİ (Ayarlar)
        # Sadece gönderilen alanları güncelliyoruz
        settings.theme = request.data.get('theme', settings.theme)
        
        # Bool değerler için string "true"/"false" ihtimaline karşı güvenli çekim
        def get_bool(key, default_val):
            val = request.data.get(key)
            if val is None: return default_val
            if isinstance(val, str): return val.lower() == 'true'
            return bool(val)

        settings.study_reminders = get_bool('study_reminders', settings.study_reminders)
        settings.quiz_notifications = get_bool('quiz_notifications', settings.quiz_notifications)
        settings.auto_card_transition = get_bool('auto_card_transition', settings.auto_card_transition)
        settings.shuffle_cards = get_bool('shuffle_cards', settings.shuffle_cards)
        settings.sound_effects = get_bool('sound_effects', settings.sound_effects)
        settings.pronunciations = get_bool('pronunciations', settings.pronunciations)

        # Int değer çekimi
        if 'transition_duration' in request.data:
            settings.transition_duration = int(request.data['transition_duration'])

        settings.save()

        return Response({
            'message': 'Profil ve ayarlar başarıyla güncellendi.',
            'username': user.username,
            'first_name': user.first_name,
            'last_name': user.last_name,
            'profile_image': user.profile_image.url if user.profile_image else None,
            'theme': settings.theme,
        }, status=status.HTTP_200_OK)