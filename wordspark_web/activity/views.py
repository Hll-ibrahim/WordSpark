from django.shortcuts import render
from datetime import timedelta
import json
import time
from django.shortcuts import render, get_object_or_404
import pytz
from collections import defaultdict
from django.http import JsonResponse
from django.utils import timezone
from django.db.models import Sum, Avg, Count
from django.contrib.auth.decorators import login_required
from rest_framework import viewsets
from rest_framework.permissions import IsAuthenticated
from rest_framework.mixins import CreateModelMixin, DestroyModelMixin, ListModelMixin
from card.models import (
     Card, Deck,Quiz,Category,QuizQuestion
)
from activity.models import StudySession,UserCardProgress,FavoriteDeck, FavoriteCard
from .serializers import (
    FavoriteDeckSerializer, FavoriteDeckListSerializer, 
    FavoriteCardSerializer, FavoriteCardListSerializer
)
class FavoriteDeckViewSet(ListModelMixin, CreateModelMixin, DestroyModelMixin, viewsets.GenericViewSet):
    serializer_class = FavoriteDeckSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        return (
            FavoriteDeck.objects
            .filter(user=self.request.user)
            .select_related('deck')
            .annotate(
                card_count=Count('deck__cards', distinct=True)
            )
            .order_by('-id')
        )

    def get_serializer_class(self):
        if self.action == 'list':
            return FavoriteDeckListSerializer
        return FavoriteDeckSerializer

    def perform_create(self, serializer):
        serializer.save(user=self.request.user)
        
class FavoriteCardViewSet(ListModelMixin, CreateModelMixin, DestroyModelMixin, viewsets.GenericViewSet):
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        return (
            FavoriteCard.objects
            .filter(user=self.request.user)
            .select_related('card', 'card__deck')
        )

    def get_serializer_class(self):
        if self.action == 'list':
            return FavoriteCardListSerializer
        return FavoriteCardSerializer

    def perform_create(self, serializer):
        serializer.save(user=self.request.user)

@login_required
def favorites_view(request):
    return render(request, 'favorites.html')
@login_required
def save_progress_view(request, card_id):
    if request.method == 'POST':
        data = json.loads(request.body)
        is_known = data.get('is_known', False)
        card = Card.objects.filter(id=card_id).first()
        
        if card:
            progress, created = UserCardProgress.objects.get_or_create(user=request.user, card=card)
            progress.repetition_count += 1
            progress.last_studied_at = timezone.now()
            if is_known:
                progress.repetition_level = min(progress.repetition_level + 1, 4)
            else:
                progress.repetition_level = 0
            progress.save()
            
            start_time = request.session.get('learning_start_time')
            duration_seconds = 0
            if start_time:
                duration_seconds = time.time() - start_time
                duration_seconds = max(1, int(duration_seconds))

                request.session['learning_start_time'] = time.time()
                
            duration_minutes = duration_seconds // 60

            StudySession.objects.create(
                user=request.user,
                deck=card.deck,
                duration_minutes=duration_minutes,
                duration_seconds=duration_seconds,
                success_rate=100.0 if is_known else 0.0,
                cards_learned=1 if is_known else 0
            )

            return JsonResponse({'status': 'success', 'level': progress.repetition_level})
    return JsonResponse({'status': 'error'}, status=400)

@login_required
def progress_view(request):
    user = request.user
    sessions = StudySession.objects.filter(user=user)
    quizzes = Quiz.objects.filter(user=user, completed_at__isnull=False)

    learned_decks_count = sessions.values('deck').distinct().count()
    avg_success = sessions.aggregate(Avg('success_rate'))['success_rate__avg'] or 0
    
    istanbul_tz = pytz.timezone('Europe/Istanbul')
    now_istanbul = timezone.now().astimezone(istanbul_tz)
    today_date = now_istanbul.date()
    
    start_of_week = today_date - timedelta(days=today_date.weekday())

    weekly_total_seconds = [0, 0, 0, 0, 0, 0, 0]
    total_seconds_all = 0

    # Süre Hesaplamaları
    for session in sessions:
        session_local = session.created_at.astimezone(istanbul_tz).date()
        duration_seconds = session.duration_seconds if session.duration_seconds else 0
        if duration_seconds > 300:
            duration_seconds = 300
        total_seconds_all += duration_seconds
        delta_days = (session_local - start_of_week).days
        if 0 <= delta_days < 7:
            weekly_total_seconds[delta_days] += duration_seconds
            
    for quiz in quizzes:
        quiz_local = quiz.completed_at.astimezone(istanbul_tz).date()
        duration_seconds = int((quiz.completed_at - quiz.created_at).total_seconds())
        if duration_seconds > 300:
            duration_seconds = 300
        elif duration_seconds < 0:
            duration_seconds = 0
        total_seconds_all += duration_seconds
        delta_days = (quiz_local - start_of_week).days
        if 0 <= delta_days < 7:
            weekly_total_seconds[delta_days] += duration_seconds

    total_hours = total_seconds_all // 3600
    remaining_minutes = (total_seconds_all % 3600) // 60
    remaining_seconds = total_seconds_all % 60

    weekly_minutes = [int(s // 60) for s in weekly_total_seconds]
    weekly_seconds = [int(s % 60) for s in weekly_total_seconds]
    weekly_chart_data = [round(s / 60.0, 2) for s in weekly_total_seconds]
    activity_history = []
    
    # 1. Kart çalışma (bildim/bilemedim) başarılarını listeye ekliyoruz
    for session in sessions.select_related('deck'):
        if session.success_rate is not None:
            activity_history.append({
                'deck_title': session.deck.title,
                'created_at': session.created_at,
                'success_rate': session.success_rate
            })

    # 2. Quiz başarılarını hesaplayıp AYNI listeye ekliyoruz
    for q in quizzes.select_related('deck'):
        correct_count = q.answers.filter(is_correct=True).count()
        wrong_count = q.answers.filter(is_correct=False).count()
        q_total = q.total_questions if q.total_questions > 0 else (correct_count + wrong_count)
        q_success = (correct_count / q_total * 100) if q_total > 0 else 0
        
        activity_history.append({
            'deck_title': q.deck.title,
            'created_at': q.created_at,
            'success_rate': q_success
        })

    # 3. Her iki veriyi kronolojik olarak (eskiden yeniye) sıralıyoruz
    activity_history.sort(key=lambda x: x['created_at'])

    deck_progress = defaultdict(list)
    max_sessions = 0

    for act in activity_history:
        # > 0 kuralını sildik! Artık 0'lar (bilemediğin anlar) da grafiğe düşecek.
        deck_progress[act['deck_title']].append(act['success_rate'])

    # Sadece son 15 aktiviteyi grafiğe basıyoruz
    for deck in deck_progress:
        deck_progress[deck] = deck_progress[deck][-15:]

    for rates in deck_progress.values():
        if len(rates) > max_sessions:
            max_sessions = len(rates)
            
    chart_labels = [f"{i+1}. Çalışma" for i in range(max_sessions)]
    recent_activities_qs = sessions.select_related('deck').order_by('-created_at')
    recent_activities = []
    seen_decks = set()
    
    today_start = now_istanbul.replace(hour=0, minute=0, second=0, microsecond=0)

    for session in recent_activities_qs:
        if session.deck_id not in seen_decks:
            daily_cards = sessions.filter(
                deck=session.deck, 
                created_at__gte=today_start
            ).aggregate(Sum('cards_learned'))['cards_learned__sum'] or session.cards_learned

            total_cards = session.deck.cards.count()
            learned_cards_total = UserCardProgress.objects.filter(
                user=user, 
                card__deck=session.deck, 
                repetition_level__gt=0
            ).count()
            
            is_completed = (total_cards > 0 and learned_cards_total >= total_cards)
            
            rates = deck_progress.get(session.deck.title, [])
            labels = [f"{i+1}. Çalışma" for i in range(len(rates))]

            recent_activities.append({
                'deck': session.deck,
                'cards_learned': session.cards_learned,
                'created_at': session.created_at,
                'is_completed': is_completed, 
                'id': session.deck.id,
                'chart_data': rates,     
                'chart_labels': labels   
            })
            seen_decks.add(session.deck_id)
        
        if len(recent_activities) >= 5:
            break

    context = {
        'learned_decks_count': learned_decks_count,
        'avg_success': round(avg_success),
        'total_hours': total_hours,
        'remaining_minutes': remaining_minutes,
        'remaining_seconds': remaining_seconds,
        'weekly_minutes': weekly_minutes,
        'weekly_seconds': weekly_seconds,
        'weekly_chart_data': weekly_chart_data,  
        'recent_activities': recent_activities,
    }
    
    return render(request, 'progress.html', context)

@login_required
def activity_detail_view(request, activity_id):
    deck = get_object_or_404(Deck, id=activity_id)

    # 1. Sadece çalışılan kart sayısını alıyoruz
    sessions = StudySession.objects.filter(user=request.user, deck=deck)
    total_cards_learned = sum(session.cards_learned for session in sessions)
    
    # 2. QUIZ VERİLERİ VE SÜRELERİ 
    quizzes = Quiz.objects.filter(
        user=request.user,
        deck=deck
    ).order_by('-created_at')

    quiz_history = []
    total_success_sum = 0
    quiz_count = quizzes.count()
    quiz_duration_seconds = 0

    for q in quizzes:
        if q.completed_at:
            q_duration = int((q.completed_at - q.created_at).total_seconds())
            if q_duration > 300:
                q_duration = 300
            elif q_duration < 0:
                q_duration = 0
            quiz_duration_seconds += q_duration

        correct_count = q.answers.filter(is_correct=True).count()
        wrong_count = q.answers.filter(is_correct=False).count()

        q_total = q.total_questions if q.total_questions > 0 else (correct_count + wrong_count)
        q_success = (correct_count / q_total * 100) if q_total > 0 else 0
        total_success_sum += q_success

        quiz_history.append({
            'quiz': q,
            'correct': correct_count,
            'wrong': wrong_count,
            'total': q_total
        })

    avg_success = round(total_success_sum / quiz_count, 1) if quiz_count > 0 else 0

    session_summary = {
        'deck': deck,
        'cards_learned': total_cards_learned,
        # Sadece quiz süresini ekrana gönderiyoruz
        'duration_minutes': quiz_duration_seconds // 60,
        'duration_seconds': quiz_duration_seconds % 60,
    }

    context = {
        'session': session_summary,
        'avg_success': avg_success,
        'quiz_history': quiz_history,
    }

    return render(request, 'activity_detail.html', context)