from django.shortcuts import render
import json
import time
import random
import re
from datetime import timedelta
import pytz
from django.shortcuts import render, redirect, get_object_or_404
from django.http import JsonResponse, Http404
from django.db.models import Count, Exists, OuterRef, Q, F, Sum, Avg
from django.contrib import messages
from django.utils import timezone
from django.contrib.auth.decorators import login_required
from django.views.decorators.csrf import ensure_csrf_cookie

from users.models import (
    User,
    ROLE_CHOICES, 
    LANGUAGE_CHOICES, 
    UserSettings, 
    UserTargetLanguage
)

from .models import (
    Category, 
    Deck, 
    Card, 
    Quiz, 
    QuizQuestion, 
    QuizAnswer
)
from activity.models import (
    FavoriteDeck, 
    FavoriteCard, 
    UserCardProgress, 
    LearningActivity, 
    StudySession
)

def get_accessible_deck(deck_id, user):
    deck = get_object_or_404(Deck, id=deck_id)
    # Deste public değilse ve isteği atan kişi destenin sahibi değilse engelle
    if deck.visibility != 'public' and deck.creator != user:
        raise Http404("Deste bulunamadı.")
    return deck

@login_required
def dashboard_view(request):
    user = request.user
    
    learned_cards_count = UserCardProgress.objects.filter(user=user, repetition_level__gt=0).values('card_id').distinct().count()
    
    completed_decks_count = Deck.objects.filter(cards__isnull=False).annotate(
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

    avg_quiz_success = sum(quiz_scores) / len(quiz_scores) if quiz_scores else 0
    avg_quiz_success = round(avg_quiz_success, 1)
   
    recent_activity_queryset = LearningActivity.objects.filter(user=user, deck__isnull=False).order_by('-activity_at')
    recent_activity_list = list(recent_activity_queryset[:20])

    recent_deck_ids = []
    for activity in recent_activity_list:
        if activity.deck_id not in recent_deck_ids:
            recent_deck_ids.append(activity.deck_id)

    last_studied_deck = None
    last_deck_progress = 0
    if recent_deck_ids:
        candidate_decks = Deck.objects.filter(id__in=recent_deck_ids).annotate(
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
            if deck and deck.total_cards > 0 and deck.learned_cards < deck.total_cards:
                last_studied_deck = deck
                last_deck_progress = int((deck.learned_cards / deck.total_cards) * 100)
                break

    popular_decks = (
        Deck.objects
            .select_related('creator')
            .filter(is_active=True)
            .annotate(card_count=Count('cards'))
            .filter(card_count__gt=0)
            .order_by('-card_count')[:5]
    )

    recent_activities_qs = LearningActivity.objects.filter(user=user).select_related('deck').order_by('-activity_at')[:5]
    recent_activities = []
    
    for activity in recent_activities_qs:
        deck_name = activity.deck.title if activity.deck else ""
        
        if activity.activity_type == 'quiz_completed':
            icon = 'bx bxs-bar-chart-alt-2 text-warning'
            success_rate = activity.details.get('success_rate', 0) if activity.details else 0
            text = f"Quiz sonucu: %{success_rate} başarı ({deck_name})"
        elif activity.activity_type == 'deck_completed':
            icon = 'bx bxs-check-circle text-success'
            text = f"Deste tamamlandı ({deck_name})"
        elif activity.activity_type == 'cards_learned':
            icon = 'bx bxs-book-bookmark text-primary'
            text = f"Yeni kartlar öğrenildi ({deck_name})"
        else:
            icon = 'bx bx-history text-secondary'
            text = f"Aktivite gerçekleştirildi ({deck_name})"

        recent_activities.append({
            'icon': icon,
            'text': text,
            'date': activity.activity_at
        })

    user_settings, _ = UserSettings.objects.get_or_create(user=user)
    istanbul_tz = pytz.timezone('Europe/Istanbul')
    today_start = timezone.now().astimezone(istanbul_tz).replace(hour=0, minute=0, second=0, microsecond=0)
    
    show_study_reminder = False
    if user_settings.study_reminders:
        has_studied = StudySession.objects.filter(user=user, created_at__gte=today_start).exists()
        if not has_studied:
            show_study_reminder = True
            
    show_quiz_notification = False
    if user_settings.quiz_notifications:
        has_taken_quiz = LearningActivity.objects.filter(user=user, activity_type='quiz_completed', activity_at__gte=today_start).exists()
        if not has_taken_quiz and learned_cards_count > 0:
            show_quiz_notification = True

    context = {
        'learned_cards_count': learned_cards_count,
        'completed_decks_count': completed_decks_count,
        'avg_quiz_success': avg_quiz_success,
        'last_studied_deck': last_studied_deck,
        'last_deck_progress': last_deck_progress,
        'popular_decks': popular_decks,
        'recent_activities': recent_activities,
        'show_study_reminder': show_study_reminder,
        'show_quiz_notification': show_quiz_notification,
    }
    return render(request, 'dashboard.html', context)

@login_required
def learn_view(request):
    decks = (
        Deck.objects
        .filter(
            Q(visibility='public') | Q(creator=request.user),
            is_active=True
        )
        .select_related('category', 'creator')
        .annotate(
            card_count=Count('cards', distinct=True),
            is_favorited=Exists(
                FavoriteDeck.objects.filter(
                    deck=OuterRef('pk'),
                    user=request.user
                )
            )
        )
        .distinct()
    )

    context = {'decks': decks}
    return render(request, 'learn.html', context)

@login_required
def deck_detail_view(request, pk=None):
    if not pk:
        return redirect('card:learn')
        
    deck = get_accessible_deck(pk, request.user)
    
    if not deck.is_active:
        messages.error(request, 'Bu deste şu anda kullanıma kapalı.')
        return redirect('card:learn')

    is_owner = deck.creator == request.user
    card_count = deck.cards.count()
    estimated_time = card_count * 2
    preview_cards = (
        deck.cards
        .annotate(
            is_favorited=Exists(
                FavoriteCard.objects.filter(
                    user=request.user,
                    card=OuterRef('pk')
                )
            )
        )
    )[:3]
    is_favorited = FavoriteDeck.objects.filter(
        user=request.user,
        deck=deck
    ).exists()

    context = {
        'deck': deck,
        'is_owner': is_owner,
        'card_count': card_count,
        'estimated_time': estimated_time,
        'preview_cards': preview_cards,
        'is_favorited': is_favorited,
    }

    return render(request, 'deck_detail.html', context)


@login_required
def flashcard_view(request, deck_id, only_unknown=False):
    deck = get_accessible_deck(deck_id, request.user)
        
    user_settings, created = UserSettings.objects.get_or_create(user=request.user)
        
    cards_query = deck.cards.all()
    if only_unknown:
        known_card_ids = UserCardProgress.objects.filter(
            user=request.user, card__deck=deck, repetition_level__gt=0
        ).values_list('card_id', flat=True)
        cards_query = cards_query.exclude(id__in=known_card_ids)

    if user_settings.shuffle_cards:
        cards_query = cards_query.order_by('?')
    else:
        cards_query = cards_query.order_by('id')

    cards_data = [{'id': card.id, 'front': card.front, 'back': card.back} for card in cards_query]
    context = {'deck': deck, 'cards_json': json.dumps(cards_data), 'user_settings': user_settings}
    request.session['learning_start_time'] = time.time()
    return render(request, 'flashcard.html', context)


@login_required
def deck_summary_view(request, deck_id):
    deck = get_accessible_deck(deck_id, request.user)
    
    known_card_ids = UserCardProgress.objects.filter(
        user=request.user, card__deck=deck, repetition_level__gt=0
    ).values_list('card_id', flat=True)

    known_cards = deck.cards.filter(id__in=known_card_ids)
    unknown_cards = deck.cards.exclude(id__in=known_card_ids)
        
    context = {
        'deck': deck,
        'total_cards': deck.cards.count(),
        'known_cards': known_cards,
        'unknown_cards': unknown_cards,
        'known_count': known_cards.count(),
        'unknown_count': unknown_cards.count(),
    }
    return render(request, 'deck_summary.html', context)



@login_required
def quiz_question_view(request):
    deck_id = request.GET.get('deck_id')
    deck = get_accessible_deck(deck_id, request.user) if deck_id else None
    context = {'deck': deck, 'deck_id': deck_id}
    return render(request, 'quiz_question.html', context)

@login_required
def quiz_summary_view(request):
    quiz_id = request.GET.get('quiz_id')
    quiz = Quiz.objects.filter(id=quiz_id, user=request.user).first() if quiz_id else None
    
    correct_count = 0
    wrong_count = 0
    success_rate = 0
    
    if quiz:
        correct_count = quiz.questions.filter(answers__is_correct=True).count()
        total = quiz.total_questions
        wrong_count = total - correct_count
        if total > 0:
            success_rate = round((correct_count / total) * 100, 2)
            
    if not quiz:
        messages.warning(request, "Görüntülenecek quiz özeti bulunamadı.")
        return redirect('card:learn')
            
    context = {
        'quiz': quiz,
        'correct_count': correct_count,
        'wrong_count': wrong_count,
        'success_rate': success_rate,
    }
    return render(request, 'quiz_summary.html', context)

@login_required
def my_decks_view(request):
    decks = (
        Deck.objects
        .filter(
            creator=request.user,
            is_active=True)
        .select_related('category')
        .annotate(
            is_favorited=Exists(
                FavoriteDeck.objects.filter(
                    user=request.user,
                    deck=OuterRef('pk')
                )
            )
        )
    )

    context = {'decks': decks}
    return render(request, 'my_decks.html', context)

@login_required
def create_deck_view(request):
    categories = Category.objects.all()
    if request.method == 'POST':
        title = request.POST.get('title')
        description = request.POST.get('description')
        category_id = request.POST.get('category')
        difficulty_level = request.POST.get('difficulty_level', 'beginner')
        visibility = request.POST.get('visibility', 'public')
        
        category = Category.objects.filter(id=category_id).first()
        if title and category:
            Deck.objects.create(
                title=title, description=description, category=category,
                difficulty_level=difficulty_level, visibility=visibility, creator=request.user
            )
            messages.success(request, 'Deste başarıyla oluşturuldu!')
            return redirect('card:my_decks')
            
    context = {'categories': categories}
    return render(request, 'create_deck.html', context)

@login_required
def create_card_view(request, deck_id=None):
    deck = Deck.objects.filter(id=deck_id, creator=request.user).first() or Deck.objects.filter(creator=request.user).first()
    
    if request.method == 'POST' and deck:
        front = request.POST.get('front')
        back = request.POST.get('back')
        example = request.POST.get('example_sentence')
        tag = request.POST.get('tag') 

        if front and back:
            Card.objects.create(
                deck=deck, 
                front=front, 
                back=back, 
                example_sentence=example, 
                tag=tag
            )
            messages.success(request, 'Kart başarıyla eklendi!')
            return redirect('card:create_card_with_id', deck_id=deck.id)
            
    cards = (
    deck.cards
    .annotate(
        is_favorited=Exists(
            FavoriteCard.objects.filter(
                user=request.user,
                card=OuterRef('pk')
            )
        )
    )
    if deck
    else []
)
    context = {'deck': deck, 'cards': cards}
    return render(request, 'create_card.html', context)

@login_required
@ensure_csrf_cookie
def profile_view(request):
    user = request.user

    if request.method == 'POST':
        first_name = request.POST.get('first_name', '').strip()
        last_name = request.POST.get('last_name', '').strip()
        profile_image = request.FILES.get('profile_image')

        user.first_name = first_name
        user.last_name = last_name

        if profile_image:
            user.profile_image = profile_image

        user.save()

        messages.success(
            request,
            'Profil bilgileriniz başarıyla güncellendi.'
        )

        return redirect('card:profile')

    target_language = (
        UserTargetLanguage.objects
        .filter(user=user)
        .first()
    )

    context = {
        'user': user,
        'target_language': target_language,
        'language_choices': LANGUAGE_CHOICES,
        'role_choices': ROLE_CHOICES,
    }

    return render(request, 'profile.html', context)

@login_required
def update_profile_api(request):
    if request.method != 'PATCH':
        return JsonResponse(
            {'error': 'Only PATCH requests are allowed.'},
            status=405
        )

    try:
        data = json.loads(request.body)
    except json.JSONDecodeError:
        return JsonResponse(
            {'error': 'Invalid JSON data.'},
            status=400
        )

    user = request.user

    valid_languages = dict(LANGUAGE_CHOICES)

    first_name = data.get('first_name')
    last_name = data.get('last_name')
    username = data.get('username')

    native_language = data.get('native_language')
    target_language = data.get('target_language')

    if first_name is not None:
        user.first_name = first_name.strip()

    if last_name is not None:
        user.last_name = last_name.strip()

    if username is not None:
        username = username.strip()

        if not username:
            return JsonResponse(
                {'error': 'Kullanıcı adı boş bırakılamaz.'},
                status=400
            )
        if (
            User.objects
            .exclude(id=user.id)
            .filter(username=username)
            .exists()
        ):
            return JsonResponse(
                {'error': 'Bu kullanıcı adı zaten alınmış.'},
                status=400
            )

        user.username = username
        
    if native_language is not None:
        if native_language not in valid_languages:
            return JsonResponse(
                {'error': 'Invalid native language.'},
                status=400
            )

        user.native_language = native_language

    user.save()

    current_target = UserTargetLanguage.objects.filter(user=user).first()
    if target_language is not None:
        if target_language != 'EN':
            return JsonResponse(
                {'error': 'MVP aşamasında yalnızca İngilizce öğrenilebilir.'},
                status=400
            )

        target = (
            UserTargetLanguage.objects
            .filter(user=user)
            .first()
        )

        if target:
            target.language = 'EN'
            target.save(update_fields=['language'])
        else:
            UserTargetLanguage.objects.create(
                user=user,
                language='EN',
                level='A1'
            )

        current_target = (
            UserTargetLanguage.objects
            .filter(user=user)
            .first()
        )

    return JsonResponse({
        'success': True,
        'username': user.username,
        'first_name': user.first_name,
        'last_name': user.last_name,
        'native_language': user.native_language,
        'target_language': (
            current_target.language
            if current_target
            else None
        ),
    })
