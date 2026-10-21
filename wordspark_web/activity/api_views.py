from rest_framework import viewsets
from rest_framework.permissions import IsAuthenticated
from rest_framework.views import APIView
from rest_framework.response import Response
from django.db.models import Avg, Sum
from django.utils import timezone
import datetime
from .models import (
    FavoriteDeck, FavoriteCard, 
    UserDeckProgress, UserCardProgress, 
    LearningActivity, StudySession
)

from .serializers import (
    FavoriteDeckSerializer, 
    FavoriteDeckListSerializer,
    FavoriteCardSerializer, 
    FavoriteCardListSerializer,
    UserDeckProgressSerializer,
    UserCardProgressSerializer, 
    LearningActivitySerializer,
    StudySessionSerializer
)
class FavoriteDeckViewSet(viewsets.ModelViewSet):
    permission_classes = [IsAuthenticated]
    # Favorilerde "güncelleme" olmaz (ya eklenir ya silinir), bu yüzden sadece bunlara izin veriyoruz
    http_method_names = ['get', 'post', 'delete'] 

    def get_queryset(self):
        # Kullanıcı sadece kendi favorilerini görsün/silebilsin
        return FavoriteDeck.objects.filter(user=self.request.user)

    def get_serializer_class(self):
        # Router yapısında listeleme işlemi 'list' olarak adlandırılır
        if self.action == 'list' or self.action == 'retrieve':
            return FavoriteDeckListSerializer
        return FavoriteDeckSerializer

    def perform_create(self, serializer):
        # Arka planda user id'yi otomatik ekle
        serializer.save(user=self.request.user)


class FavoriteCardViewSet(viewsets.ModelViewSet):
    permission_classes = [IsAuthenticated]
    http_method_names = ['get', 'post', 'delete']

    def get_queryset(self):
        return FavoriteCard.objects.filter(user=self.request.user)

    def get_serializer_class(self):
        if self.action == 'list' or self.action == 'retrieve':
            return FavoriteCardListSerializer
        return FavoriteCardSerializer

    def perform_create(self, serializer):
        serializer.save(user=self.request.user)


class UserDeckProgressViewSet(viewsets.ModelViewSet):
    permission_classes = [IsAuthenticated]
    serializer_class = UserDeckProgressSerializer

    def get_queryset(self):
        return UserDeckProgress.objects.filter(user=self.request.user)

    def perform_create(self, serializer):
        serializer.save(user=self.request.user)


class UserCardProgressViewSet(viewsets.ModelViewSet):
    permission_classes = [IsAuthenticated]
    serializer_class = UserCardProgressSerializer

    def get_queryset(self):
        return UserCardProgress.objects.filter(user=self.request.user)

    def perform_create(self, serializer):
        serializer.save(user=self.request.user)


class LearningActivityViewSet(viewsets.ModelViewSet):
    permission_classes = [IsAuthenticated]
    serializer_class = LearningActivitySerializer

    def get_queryset(self):
        return LearningActivity.objects.filter(user=self.request.user).order_by('-activity_at')

    def perform_create(self, serializer):
        serializer.save(user=self.request.user)


class StudySessionViewSet(viewsets.ModelViewSet):
    permission_classes = [IsAuthenticated]
    serializer_class = StudySessionSerializer

    def get_queryset(self):
        return StudySession.objects.filter(user=self.request.user).order_by('-created_at')

    def perform_create(self, serializer):
        serializer.save(user=self.request.user)
        
class ProgressSummaryAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        user = request.user
        sessions = StudySession.objects.filter(user=user)

        learned_decks_count = sessions.values('deck').distinct().count()
        total_time = sessions.aggregate(total=Sum('duration_seconds'))['total'] or 0
        avg_success = sessions.aggregate(avg=Avg('success_rate'))['avg'] or 0.0

        today = timezone.now().date()
        start_of_week = today - datetime.timedelta(days=today.weekday())
        weekly_seconds = [0] * 7
        
        for s in sessions.filter(created_at__gte=start_of_week):
            day_idx = (s.created_at.date() - start_of_week).days
            if 0 <= day_idx < 7:
                weekly_seconds[day_idx] += s.duration_seconds

        # Bütün oturumları çekip benzersiz destelere göre grupluyoruz
        all_sessions = sessions.select_related('deck').order_by('-created_at')
        seen_decks = set()
        recent_decks = []

        for s in all_sessions:
            if s.deck_id not in seen_decks:
                seen_decks.add(s.deck_id)
                
                # Bu desteye ait TÜM geçmişi çek
                deck_history = sessions.filter(deck_id=s.deck_id).order_by('-created_at')
                quiz_history = []
                
                for dh in deck_history:
                    correct = dh.cards_learned
                    rate = dh.success_rate
                    # Backend'de total soru sayısını formülden buluyoruz
                    if rate > 0:
                        total = int(round(correct / (rate / 100)))
                    else:
                        total = correct
                    wrong = total - correct

                    quiz_history.append({
                        "date": dh.created_at.isoformat(),
                        "total_questions": total,
                        "correct_answers": correct,
                        "wrong_answers": wrong,
                        "success_rate": rate
                    })

                recent_decks.append({
                    "deck_id": s.deck.id,
                    "deck_title": s.deck.title,
                    "learned_cards": s.cards_learned,
                    "success_rate": s.success_rate,
                    "study_time": s.duration_seconds,
                    "last_studied_at": s.created_at.isoformat(),
                    "quiz_history": quiz_history  # GEÇMİŞ VERİSİ BURADA EKLENDİ
                })
                
            if len(recent_decks) >= 10:
                break

        return Response({
            "learned_decks_count": learned_decks_count,
            "total_study_time_seconds": total_time,
            "average_quiz_success": round(avg_success, 1),
            "weekly_seconds": weekly_seconds,
            "recent_decks": recent_decks
        })