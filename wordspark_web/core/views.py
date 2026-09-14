import secrets
from datetime import timedelta
import json
import random
import re
import time
from django.shortcuts import render, get_object_or_404
from .models import StudySession, Quiz,Deck
from django.db import models
from django.db.models import Sum, Avg, Count
from django.db.models import Count, Exists, OuterRef, Q, F, Sum, Avg
from django.contrib import messages
from django.contrib.auth.views import LoginView, LogoutView, PasswordChangeView, PasswordResetConfirmView, PasswordResetView
from django.contrib.auth.decorators import login_required
from django.contrib.auth.decorators import user_passes_test
from django.core.mail import send_mail
from django.shortcuts import redirect, render,get_object_or_404
from django.template.loader import render_to_string
from django.utils import timezone
import pytz
from django.views import View
from django.views.decorators.csrf import ensure_csrf_cookie
from django.views.generic import CreateView, FormView
from django.urls import reverse_lazy
from django.http import JsonResponse
from rest_framework import viewsets, status
from rest_framework.decorators import action
from rest_framework.response import Response
from rest_framework.permissions import IsAuthenticated, IsAdminUser
from rest_framework.views import APIView
from rest_framework.exceptions import PermissionDenied
from rest_framework.mixins import CreateModelMixin, DestroyModelMixin, ListModelMixin
from collections import defaultdict
from .permissions import IsOwnerOrReadOnly, IsDeckOwner
from .models import (
    Category, Deck, Card, FavoriteDeck, FavoriteCard,
    UserCardProgress, EmailVerification, User, Quiz,
    QuizQuestion, QuizAnswer, LearningActivity, StudySession, UserTargetLanguage, ROLE_CHOICES, LANGUAGE_CHOICES, UserSettings
)
from .serializers import (
    CategorySerializer, DeckListSerializer, DeckDetailSerializer,
    CardSerializer, CardSummarySerializer, FavoriteDeckSerializer,
    QuizSerializer, FavoriteDeckListSerializer, FavoriteCardSerializer, FavoriteCardListSerializer,
)
from .forms import CustomPasswordChangeForm, EmailVerificationForm, LoginForm, RegisterForm

def superuser_required(view_func):
    return user_passes_test(
        lambda user: user.is_authenticated and user.is_superuser
    )(view_func)

@superuser_required
def admin_dashboard_view(request):
    recent_users = User.objects.order_by('-date_joined')[:5]
    recent_decks = Deck.objects.select_related('creator').order_by('-created_at')[:5]

    recent_actions = []

    for user in recent_users:
        recent_actions.append({
            'type': 'user',
            'title': 'Yeni kullanıcı kaydı',
            'description': f'{user.username} kayıt oldu',
            'date': user.date_joined,
        })

    for deck in recent_decks:
        creator_name = (
            deck.creator.username
            if deck.creator
            else 'Silinmiş kullanıcı'
        )

        recent_actions.append({
            'type': 'deck',
            'title': 'Yeni deste oluşturuldu',
            'description': f'{deck.title} • {creator_name}',
            'date': deck.created_at,
        })

    recent_actions.sort(
        key=lambda action: action['date'],
        reverse=True
    )

    context = {
        'user_count': User.objects.count(),
        'deck_count': Deck.objects.count(),
        'card_count': Card.objects.count(),
        'recent_actions': recent_actions[:5],
    }

    return render(request, 'admin/dashboard.html', context)

@superuser_required
def admin_users_view(request):
    users = User.objects.all().order_by('-date_joined')

    return render(
        request,
        'admin/users.html',
        {
            'users': users,
            'role_choices': ROLE_CHOICES,
        }
    )
    
@superuser_required
def admin_user_edit_view(request, pk):
    user = get_object_or_404(User, pk=pk)

    if request.method == 'POST':
        username = request.POST.get('username', '').strip()
        first_name = request.POST.get('first_name', '').strip()
        last_name = request.POST.get('last_name', '').strip()
        email = request.POST.get('email', '').strip()
        role = request.POST.get('role', 'student')
        is_active = request.POST.get('is_active') == 'on'

        if not username or not email:
            messages.error(request, 'Kullanıcı adı ve e-posta zorunludur.')
        elif User.objects.filter(username=username).exclude(pk=user.pk).exists():
            messages.error(request, 'Bu kullanıcı adı zaten kullanılıyor.')
        elif User.objects.filter(email=email).exclude(pk=user.pk).exists():
            messages.error(request, 'Bu e-posta adresi zaten kullanılıyor.')
        elif role not in dict(ROLE_CHOICES):
            messages.error(request, 'Geçersiz rol seçildi.')
        else:
            user.username = username
            user.first_name = first_name
            user.last_name = last_name
            user.email = email
            user.role = role
            user.is_active = is_active
            user.save()

            messages.success(
                request,
                f'{user.username} kullanıcısının bilgileri güncellendi.'
            )

            return redirect('admin_users')

    users = User.objects.all().order_by('-date_joined')

    return render(
        request,
        'admin/users.html',
        {
            'users': users,
            'edit_user': user,
            'role_choices': ROLE_CHOICES,
        }
    )

@superuser_required
def admin_user_delete_view(request, pk):
    user = get_object_or_404(User, pk=pk)

    if request.method == 'POST':
        if user.pk == request.user.pk:
            messages.error(request, 'Kendi admin hesabınızı silemezsiniz.')
        else:
            username = user.username
            user.delete()

            messages.success(
                request,
                f'{username} kullanıcısı silindi.'
            )

    return redirect('admin_users')

@superuser_required
def admin_decks_view(request):
    decks = Deck.objects.select_related(
        'creator',
        'category'
    ).annotate(
        card_count=Count('cards')
    )

    return render(
        request,
        'admin/decks.html',
        {'decks': decks}
    )

@superuser_required
def admin_deck_detail_view(request, pk):
    deck = Deck.objects.select_related(
        'creator',
        'category'
    ).get(pk=pk)

    cards = deck.cards.all().order_by('id')

    return render(
        request,
        'admin/deck_detail.html',
        {
            'deck': deck,
            'cards': cards,
        }
    )

@superuser_required
def admin_deck_edit_view(request, pk):
    deck = get_object_or_404(Deck, pk=pk)

    if request.method == 'POST':
        title = request.POST.get('title', '').strip()
        description = request.POST.get('description', '').strip()
        difficulty_level = request.POST.get('difficulty_level', '')
        visibility = request.POST.get('visibility', '')
        is_active = request.POST.get('is_active') == 'on'
        category_id = request.POST.get('category')

        valid_difficulties = dict(Deck.DIFFICULTY_CHOICES)
        valid_visibilities = dict(Deck.VISIBILITY_CHOICES)

        if not title:
            messages.error(request, 'Deste adı boş bırakılamaz.')
        elif not category_id:
            messages.error(request, 'Kategori seçilmelidir.')
        elif difficulty_level not in valid_difficulties:
            messages.error(request, 'Geçersiz seviye seçildi.')
        elif visibility not in valid_visibilities:
            messages.error(request, 'Geçersiz görünürlük seçildi.')
        else:
            category = get_object_or_404(Category, pk=category_id)

            deck.title = title
            deck.description = description
            deck.category = category
            deck.difficulty_level = difficulty_level
            deck.visibility = visibility
            deck.is_active = is_active
            deck.save()

            messages.success(
                request,
                f'"{deck.title}" destesi güncellendi.'
            )

            return redirect('admin_decks')

    decks = Deck.objects.select_related(
        'creator',
        'category'
    ).annotate(
        card_count=Count('cards')
    )

    return render(
    request,
    'admin/decks.html',
    {
        'decks': decks,
        'edit_deck': deck,
        'categories': Category.objects.all().order_by('name'),
        'difficulty_choices': Deck.DIFFICULTY_CHOICES,
        'visibility_choices': Deck.VISIBILITY_CHOICES,
    }
)

@superuser_required
def admin_deck_delete_view(request, pk):
    deck = get_object_or_404(Deck, pk=pk)

    if request.method == 'POST':
        title = deck.title
        deck.delete()

        messages.success(
            request,
            f'"{title}" destesi silindi.'
        )

    return redirect('admin_decks')


@superuser_required
def admin_card_edit_view(request, pk):
    card = get_object_or_404(
        Card.objects.select_related('deck'),
        pk=pk
    )

    if request.method == 'POST':
        front = request.POST.get('front', '').strip()
        back = request.POST.get('back', '').strip()
        example_sentence = request.POST.get('example_sentence', '').strip()
        tag = request.POST.get('tag', '').strip()

        if not front or not back:
            messages.error(
                request,
                'Ön yüz ve arka yüz boş bırakılamaz.'
            )
        else:
            card.front = front
            card.back = back
            card.example_sentence = example_sentence
            card.tag = tag
            card.save()

            messages.success(
                request,
                f'"{card.front}" kartı güncellendi.'
            )

            return redirect(
                'admin_deck_detail',
                pk=card.deck_id
            )

    deck = card.deck
    cards = deck.cards.all().order_by('id')

    return render(
        request,
        'admin/deck_detail.html',
        {
            'deck': deck,
            'cards': cards,
            'edit_card': card,
        }
    )

@superuser_required
def admin_card_delete_view(request, pk):
    card = get_object_or_404(
        Card.objects.select_related('deck'),
        pk=pk
    )

    deck_id = card.deck_id

    if request.method == 'POST':
        front = card.front
        card.delete()

        messages.success(
            request,
            f'"{front}" kartı silindi.'
        )

    return redirect(
        'admin_deck_detail',
        pk=deck_id
    )

class RegisterView(CreateView):
    form_class = RegisterForm
    template_name = 'register.html'

    def dispatch(self, request, *args, **kwargs):
        if request.user.is_authenticated:
            return redirect('login')
        return super().dispatch(request, *args, **kwargs)

    def form_valid(self, form):
        user = form.save(commit=False)
        user.is_active = False
        user.save()
        now = timezone.now()
        code = f"{secrets.randbelow(1_000_000):06d}"
        EmailVerification.objects.create(
            user=user,
            code=code,
            expires_at=now + timedelta(minutes=5)
        )
        self.request.session['verification_user_id'] = user.id
        html_message = render_to_string(
            'password/email_verification.html',
            {
                'username': user.get_username(),
                'code': code,
            }
        )

        send_mail(
            subject='WordSpark - E-posta Doğrulama',
            message=(
                f'Merhaba {user.get_username()},\n\n'
                f'WordSpark doğrulama kodunuz: {code}\n\n'
                'Bu kod 5 dakika boyunca geçerlidir.'
            ),
            from_email=None,
            recipient_list=[user.email],
            html_message=html_message,
            fail_silently=False,
        )
        messages.success(self.request, 'A verification code has been sent to your email.')
        return redirect('verify_email')


class UserLoginView(LoginView):
    template_name = 'login.html'
    authentication_form = LoginForm
    redirect_authenticated_user = True

    def get_success_url(self):
        if self.request.user.is_superuser:
            return reverse_lazy('admin_dashboard')

        return super().get_success_url()

class VerifyEmailView(FormView):
    form_class = EmailVerificationForm
    template_name = 'verify_email.html'

    def dispatch(self, request, *args, **kwargs):
        if not request.session.get('verification_user_id'):
            return redirect('register')
        return super().dispatch(request, *args, **kwargs)

    def form_valid(self, form):
        user_id = self.request.session.get('verification_user_id')
        code = form.cleaned_data['code']
        verification = (
            EmailVerification.objects
            .filter(user_id=user_id, code=code, verified_at__isnull=True, expires_at__gt=timezone.now())
            .select_related('user')
            .first()
        )
        if verification is None:
            form.add_error('code', 'Invalid or expired verification code.')
            return self.form_invalid(form)

        user = verification.user
        user.is_active = True
        user.save(update_fields=['is_active'])
        verification.verified_at = timezone.now()
        verification.save(update_fields=['verified_at'])
        self.request.session.pop('verification_user_id', None)
        messages.success(self.request, 'Your email has been verified successfully.')
        return redirect('login')


class ResendVerificationCodeView(View):
    def post(self, request, *args, **kwargs):
        user_id = request.session.get('verification_user_id')
        if not user_id:
            return redirect('register')

        user = User.objects.filter(id=user_id, is_active=False).first()

        if user is None:
            request.session.pop('verification_user_id', None)
            return redirect('register')

        now = timezone.now()
        EmailVerification.objects.filter(user=user, verified_at__isnull=True).update(expires_at=now)

        code = f"{secrets.randbelow(1_000_000):06d}"
        EmailVerification.objects.create(
            user=user,
            code=code,
            expires_at=now + timedelta(minutes=5)
        )
        html_message = render_to_string(
            'password/email_verification.html',
            {
                'username': user.get_username(),
                'code': code,
            }
        )

        send_mail(
            subject='WordSpark - E-posta Doğrulama Kodunuz',
            message=(
                f'Merhaba {user.get_username()},\n\n'
                f'Yeni doğrulama kodunuz: {code}\n\n'
                'Bu kod 5 dakika boyunca geçerlidir.'
            ),
            from_email=None,
            recipient_list=[user.email],
            html_message=html_message,
            fail_silently=False,
        )
        messages.success(request, 'A new verification code has been sent.')
        return redirect('verify_email')


class UserLogoutView(LogoutView):
    next_page = reverse_lazy('login')
    
class CustomPasswordChangeView(PasswordChangeView):
    template_name = 'password/password_change.html'
    form_class = CustomPasswordChangeForm
    success_url = reverse_lazy('profile')

    def form_valid(self, form):
        response = super().form_valid(form)

        html_message = render_to_string(
            'password/password_reset_email.html',
            {
                'user': self.request.user,
                'password_changed': True,
            }
        )

        send_mail(
            subject='WordSpark - Şifreniz Değiştirildi',
            message=(
                f'Merhaba {self.request.user.get_username()},\n\n'
                'WordSpark hesabınızın şifresi başarıyla değiştirildi.\n\n'
                'Bu işlemi siz yapmadıysanız hesabınızın güvenliğini kontrol etmenizi öneririz.'
            ),
            from_email=None,
            recipient_list=[self.request.user.email],
            html_message=html_message,
            fail_silently=False,
        )

        return response
    
class CustomPasswordResetView(PasswordResetView):
    template_name = 'password/password_reset.html'
    email_template_name = 'password/password_reset_email.txt'
    html_email_template_name = 'password/password_reset_email.html'
    subject_template_name = 'password/password_reset_subject.txt'
    success_url = reverse_lazy('password_reset_done')


class CustomPasswordResetConfirmView(PasswordResetConfirmView):

    def form_valid(self, form):
        response = super().form_valid(form)

        html_message = render_to_string(
            'password/password_reset_email.html',
            {
                'user': form.user,
                'password_changed': True,
            }
        )

        send_mail(
            subject='WordSpark - Şifreniz Değiştirildi',
            message=(
                f'Merhaba {form.user.get_username()},\n\n'
                'WordSpark hesabınızın şifresi başarıyla değiştirildi.\n\n'
                'Bu işlemi siz yapmadıysanız hesabınızın güvenliğini kontrol etmenizi öneririz.'
            ),
            from_email=None,
            recipient_list=[form.user.email],
            html_message=html_message,
            fail_silently=False,
        )

        return response

class CategoryViewSet(viewsets.ModelViewSet):
    queryset = Category.objects.all()
    serializer_class = CategorySerializer

    def get_permissions(self):
        if self.action in ['list', 'retrieve']:
            permission_classes = [IsAuthenticated]
        else:
            permission_classes = [IsAdminUser]
        return [permission() for permission in permission_classes]


class DeckViewSet(viewsets.ModelViewSet):
    permission_classes = [IsAuthenticated, IsOwnerOrReadOnly]

    def get_permissions(self):
        if self.action == 'favorite':
            return [IsAuthenticated()]
        return [permission() for permission in self.permission_classes]
    
    def get_serializer_class(self):
        if self.action == 'retrieve':
            return DeckDetailSerializer
        return DeckListSerializer

    filterset_fields = ['category', 'difficulty_level', 'visibility', 'creator']
    search_fields = ['title', 'description']

    def get_queryset(self):
        user = self.request.user
        favorite_subquery = FavoriteDeck.objects.filter(user=user, deck=OuterRef('pk'))
        return Deck.objects.filter(
            models.Q(visibility='public') | models.Q(creator=user)
        ).select_related('category', 'creator').annotate(
            card_count=Count('cards', distinct=True),
            is_favorited=Exists(favorite_subquery)
        )

    def perform_create(self, serializer):
        serializer.save(creator=self.request.user)
        
    @action(detail=True, methods=['post'])
    def favorite(self, request, pk=None):
        deck = self.get_object()

        favorite, created = FavoriteDeck.objects.get_or_create(
            user=request.user,
            deck=deck
        )

        if not created:
            favorite.delete()
            is_favorited = False
        else:
            is_favorited = True

        return Response({
            'deck_id': deck.id,
            'is_favorited': is_favorited
        })      

    @action(detail=True, methods=['get'], url_path='summary')
    def summary(self, request, pk=None):
        deck = self.get_object()
        known_card_ids = UserCardProgress.objects.filter(
            user=request.user, card__deck=deck, repetition_level__gt=0
        ).values_list('card_id', flat=True)
        known_cards = list(deck.cards.filter(id__in=known_card_ids))
        unknown_cards = list(deck.cards.exclude(id__in=known_card_ids))
        return Response({
            'deck_id': deck.id,
            'deck_title': deck.title,
            'total_cards': len(known_cards) + len(unknown_cards),
            'known_count': len(known_cards),
            'unknown_count': len(unknown_cards),
            'known_cards': CardSummarySerializer(known_cards, many=True).data,
            'unknown_cards': CardSummarySerializer(unknown_cards, many=True).data,
        })
        
        
class CardViewSet(viewsets.ModelViewSet):
    serializer_class = CardSerializer
    filterset_fields = ['deck']

    def get_permissions(self):
        if self.action in ['review', 'favorite']:
            permission_classes = [IsAuthenticated]
        else:
            permission_classes = [IsAuthenticated, IsDeckOwner]
        return [permission() for permission in permission_classes]

    def get_queryset(self):
        user = self.request.user
        favorite_subquery = FavoriteCard.objects.filter(user=user, card=OuterRef('pk'))
        return Card.objects.filter(
            models.Q(deck__visibility='public') | models.Q(deck__creator=user)
        ).select_related('deck').annotate(is_favorited=Exists(favorite_subquery))

    def perform_create(self, serializer):
        deck = serializer.validated_data.get('deck')
        if deck is None or deck.creator_id != self.request.user.id:
            raise PermissionDenied('You can only add cards to your own decks.')
        serializer.save()
    
    @action(detail=True, methods=['post'], url_path='review')
    def review(self, request, pk=None):
        card = self.get_object()
        is_known = request.data.get('is_known')

        if not isinstance(is_known, bool):
            return Response({'detail': 'is_known must be a boolean.'}, status=status.HTTP_400_BAD_REQUEST)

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
            'repetition_count': progress.repetition_count,
            'next_review_at': progress.next_review_at,
            'last_studied_at': progress.last_studied_at,
        }, status=status.HTTP_200_OK)

    @action(detail=True, methods=['post'], url_path='favorite')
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
            .order_by('-card_count')[:3]
    )

    recent_activities_qs = LearningActivity.objects.filter(user=user).select_related('deck').order_by('-activity_at')[:4]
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
    deck = Deck.objects.filter(pk=pk).first() if pk else Deck.objects.first()

    if not deck:
        return redirect('learn')
    
    if not deck.is_active:
        messages.error(request, 'Bu deste şu anda kullanıma kapalı.')
        return redirect('learn')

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
    deck = Deck.objects.filter(id=deck_id).first()
    if not deck:
        return redirect('learn')
        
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
    deck = Deck.objects.filter(id=deck_id).first()
    if not deck:
        return redirect('learn')
    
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
    deck = Deck.objects.filter(id=deck_id).first() if deck_id else None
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
def favorites_view(request):
    return render(request, 'favorites.html')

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
            return redirect('my_decks')
            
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
            return redirect('create_card_with_id', deck_id=deck.id) if deck_id else redirect('create_card')
            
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


class QuizViewSet(viewsets.ModelViewSet):
    serializer_class = QuizSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        return Quiz.objects.filter(user=self.request.user).select_related('deck').prefetch_related('questions')

    @action(detail=False, methods=['post'], url_path='start-quiz')
    def start_quiz(self, request):
        deck_id = request.data.get('deck_id')
        requested_count = request.data.get('question_count', 10)

        if not deck_id:
            return Response({'detail': 'deck_id is required.'}, status=status.HTTP_400_BAD_REQUEST)

        try:
            requested_count = int(requested_count)
        except (TypeError, ValueError):
            return Response({'detail': 'question_count must be an integer.'}, status=status.HTTP_400_BAD_REQUEST)

        if requested_count <= 0:
            return Response({'detail': 'question_count must be greater than 0.'}, status=status.HTTP_400_BAD_REQUEST)

        try:
            deck = Deck.objects.get(
                models.Q(visibility='public') | models.Q(creator=request.user),
                id=deck_id
            )
        except Deck.DoesNotExist:
            return Response({'detail': 'Deck not found.'}, status=status.HTTP_404_NOT_FOUND)

        cards = list(deck.cards.all())
        if not cards:
            return Response({'detail': 'This deck has no cards.'}, status=status.HTTP_400_BAD_REQUEST)

        sample_size = min(requested_count, len(cards))
        selected_cards = random.sample(cards, sample_size)
        quiz = Quiz.objects.create(user=request.user, deck=deck, total_questions=sample_size)

        for card in selected_cards:
            question_text = f"{card.front} kelimesinin Türkçe karşılığı nedir?"
            correct_answer = card.back

            if card.example_sentence and re.search(rf'\b{re.escape(card.front)}\b', card.example_sentence, re.IGNORECASE):
                question_text = re.sub(rf'\b{re.escape(card.front)}\b', '_______', card.example_sentence, count=1, flags=re.IGNORECASE)
                correct_answer = card.front
                options = [correct_answer]
                other_cards = [other_card for other_card in cards if other_card.id != card.id]
                random.shuffle(other_cards)
                for other_card in other_cards:
                    if other_card.front not in options:
                        options.append(other_card.front)
                    if len(options) == 4:
                        break
            else:
                options = [correct_answer]
                other_cards = [other_card for other_card in cards if other_card.id != card.id]
                random.shuffle(other_cards)
                for other_card in other_cards:
                    if other_card.back not in options:
                        options.append(other_card.back)
                    if len(options) == 4:
                        break

            random.shuffle(options)
            QuizQuestion.objects.create(quiz=quiz, card=card, question_text=question_text, correct_answer=correct_answer, options=options)
            
        return Response(QuizSerializer(quiz).data, status=status.HTTP_201_CREATED)
        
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
        
        previous_quiz = Quiz.objects.filter(
            user=request.user, deck=quiz.deck, completed_at__isnull=False, completed_at__lt=completion_time
        ).order_by('-completed_at').first()

        previous_score = None
        previous_correct_count = None
        previous_total_questions = None
        improvement = None

        if previous_quiz:
            previous_correct_count = QuizAnswer.objects.filter(quiz=previous_quiz, is_correct=True).count()
            previous_total_questions = previous_quiz.total_questions
            previous_score = ((previous_correct_count / previous_total_questions) * 100 if previous_total_questions > 0 else 0)

            if success_rate > previous_score:
                improvement = 'Geliştirildi'
            elif success_rate < previous_score:
                improvement = 'Geriledi'
            else:
                improvement = 'Aynı'

        quiz.completed_at = completion_time
        quiz.save(update_fields=['completed_at'])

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
        
        duration_seconds = max(
            0,
            int((completion_time - quiz.created_at).total_seconds())
        )

        duration_minutes = duration_seconds // 60
        StudySession.objects.create(
            user=request.user,
            deck=quiz.deck,
            duration_minutes=duration_minutes,
            duration_seconds=duration_seconds,
            success_rate=success_rate,
            cards_learned=correct_count
        )

        return Response({
            'quiz_id': quiz.id,
            'total_questions': total_questions,
            'correct_count': correct_count,
            'wrong_count': wrong_count,
            'success_rate': round(success_rate, 2),
            'completed_at': quiz.completed_at,
            'previous_quiz': {
                'score': round(previous_score, 2) if previous_score is not None else None,
                'correct_count': previous_correct_count,
                'total_questions': previous_total_questions,
            } if previous_quiz else None,
            'improvement': improvement,
        }, status=status.HTTP_200_OK)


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
            duration_minutes = 0
            duration_seconds = 0
            if start_time:
                duration_seconds = time.time() - start_time
                duration_seconds = max(1, int(duration_seconds))
                duration_minutes = int(duration_seconds // 60)
            StudySession.objects.create(
                user=request.user,
                deck=card.deck,
                duration_minutes=duration_minutes,
                duration_seconds=duration_seconds,
                success_rate=100.0 if is_known else 0.0,
                cards_learned=1 if is_known else 0
            )
            request.session.pop('learning_start_time', time.time())

            return JsonResponse({'status': 'success', 'level': progress.repetition_level})
    return JsonResponse({'status': 'error'}, status=400)


@login_required
def progress_view(request):
    user = request.user
    sessions = StudySession.objects.filter(user=user)

    learned_decks_count = sessions.values('deck').distinct().count()
    avg_success = sessions.aggregate(Avg('success_rate'))['success_rate__avg'] or 0
    
    istanbul_tz = pytz.timezone('Europe/Istanbul')
    now_istanbul = timezone.now().astimezone(istanbul_tz)
    today_date = now_istanbul.date()
    
    start_of_week = today_date - timedelta(days=today_date.weekday())

    weekly_minutes = [0, 0, 0, 0, 0, 0, 0]
    weekly_seconds = [0, 0, 0, 0, 0, 0, 0]
    total_minutes = 0
    total_seconds = 0

    sessions_seconds=[0] * sessions.count()
    i=0
    for session in sessions:
        session_local = session.created_at.astimezone(istanbul_tz).date()
        duration = session.duration_minutes if session.duration_minutes is not None else 0
        duration_seconds = session.duration_seconds if session.duration_seconds is not None else 0

        if duration > 5:
            duration = 5
            
        total_minutes += duration
        total_seconds += duration_seconds

        delta_days = (session_local - start_of_week).days
        if 0 <= delta_days < 7:
            weekly_minutes[delta_days] += duration
            weekly_seconds[delta_days] += duration_seconds

        sessions_seconds[i] = duration_seconds
        i+=1
            
    total_hours = total_minutes // 60
    remaining_minutes = total_minutes % 60
    remaining_seconds = total_seconds % 60

    ordered_sessions = sessions.select_related('deck').order_by('created_at')
    
    deck_progress = defaultdict(list)
    max_sessions = 0

    for session in ordered_sessions:
        if session.success_rate and session.success_rate > 0:
            deck_title = session.deck.title
            deck_progress[deck_title].append(session.success_rate)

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
        'recent_activities': recent_activities,
    }
    
    return render(request, 'progress.html', context)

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

        return redirect('profile')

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

@login_required
def settings_view(request):
    settings_obj, created = UserSettings.objects.get_or_create(user=request.user)

    if request.method == 'POST':
        settings_obj.theme = request.POST.get('theme', 'light')
        settings_obj.study_reminders = request.POST.get('study_reminders') == 'True'
        settings_obj.quiz_notifications = request.POST.get('quiz_notifications') == 'True'
        settings_obj.auto_card_transition = request.POST.get('auto_card_transition') == 'True'
        settings_obj.transition_duration = int(request.POST.get('transition_duration', 5))
        settings_obj.shuffle_cards = request.POST.get('shuffle_cards') == 'True'
        settings_obj.sound_effects = request.POST.get('sound_effects') == 'True'
        settings_obj.pronunciations = request.POST.get('pronunciations') == 'True'
        
        settings_obj.save()
        messages.success(request, 'Ayarlarınız başarıyla güncellendi.')
        return redirect('settings')

    context = {'settings': settings_obj}
    return render(request, 'settings.html', context)

class DashboardView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        user = request.user
        first_name = user.first_name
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
        ).order_by('-favorite_count', '-created_at')[:3]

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

        recent_activities_queryset = LearningActivity.objects.filter(user=user).select_related('deck').order_by('-activity_at')[:3]
        recent_activities = []

        for activity in recent_activities_queryset:
            recent_activities.append({
                'activity_type': activity.activity_type,
                'message': activity_messages.get(activity.activity_type, 'Aktivite gerçekleştirildi'),
                'deck_id': activity.deck_id,
                'deck_title': activity.deck.title if activity.deck else None,
                'activity_at': activity.activity_at,
            })

        return Response({
            'user': {'first_name': first_name},
            'statistics': {
                'completed_decks': completed_deck_count,
                'learned_cards': learned_card_count,
                'average_quiz_success': round(average_quiz_success, 2),
            },
            'continue_learning': continue_deck,
            'popular_decks': popular_decks,
            'recent_activities': recent_activities,
        })
@login_required
def activity_detail_view(request, activity_id):
    deck = get_object_or_404(Deck, id=activity_id)

    sessions = StudySession.objects.filter(
        user=request.user,
        deck=deck
    ).order_by('-created_at')

    total_cards_learned = sum(session.cards_learned for session in sessions)
    
    total_duration_seconds = sum(
        session.duration_seconds if session.duration_seconds else 0 for session in sessions
    )

    total_duration_minutes = total_duration_seconds // 60

    if total_duration_seconds > 0 and total_duration_minutes == 0:
        total_duration_minutes = 1

    quizzes = Quiz.objects.filter(
        user=request.user,
        deck=deck
    ).order_by('-created_at')

    quiz_history = []
    total_success_sum = 0
    quiz_count = quizzes.count()

    for q in quizzes:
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

    avg_success = round(
        total_success_sum / quiz_count, 1
    ) if quiz_count > 0 else 0

    session_summary = {
        'deck': deck,
        'cards_learned': total_cards_learned,
        'duration_minutes': total_duration_minutes,
    }

    context = {
        'session': session_summary,
        'avg_success': avg_success,
        'quiz_history': quiz_history,
    }

    return render(request, 'activity_detail.html', context)