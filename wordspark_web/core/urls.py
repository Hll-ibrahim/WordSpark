from django.urls import path
from . import views
from django.conf import settings
from django.conf.urls.static import static
from django.contrib.auth import views as auth_views
from django.urls import path, reverse_lazy
from .views import (
    dashboard_view,
    RegisterView,
    UserLoginView,
    VerifyEmailView,
    ResendVerificationCodeView,
    UserLogoutView,
    favorites_view,
    my_decks_view,
    create_deck_view,
    learn_view,
    deck_detail_view,
    flashcard_view,
    deck_summary_view,
    quiz_question_view,
    quiz_summary_view,
    create_card_view,
    save_progress_view,
    progress_view,
    profile_view,
    update_profile_api,
    settings_view,
    CustomPasswordChangeView,
    CustomPasswordResetConfirmView,
    CustomPasswordResetView,
)

urlpatterns = [
    path('', dashboard_view, name='dashboard'), 
    path('login/', UserLoginView.as_view(), name='login'),
    path('register/', RegisterView.as_view(), name='register'),
    path('verify-email/', VerifyEmailView.as_view(), name='verify_email'),
    path('resend-verification-code/', ResendVerificationCodeView.as_view(), name='resend_verification_code'),
    path('logout/', UserLogoutView.as_view(), name='logout'),
    path('my-decks/', my_decks_view, name='my_decks'),
    path('deck/create/', create_deck_view, name='create_deck'),
    path('learn/', learn_view, name='learn'),
    path('deck/detail/<int:pk>/', deck_detail_view, name='deck_detail'),
    path('deck/flashcard/<int:deck_id>/', flashcard_view, name='flashcard'),
    path('deck/flashcard/<int:deck_id>/unknown/', flashcard_view, {'only_unknown': True}, name='flashcard_unknown'),
    path('deck/summary/<int:deck_id>/', deck_summary_view, name='deck_summary'),
    path('quiz/question/', quiz_question_view, name='quiz_question'),
    path('quiz/summary/', quiz_summary_view, name='quiz_summary'),
    path('deck/card/<int:card_id>/progress/', save_progress_view, name='save_progress'),
    path('deck/card/create/<int:deck_id>/', create_card_view, name='create_card_with_id'),
    path('favorites/', favorites_view, name='favorites'),
    path('ilerleme/', progress_view, name='progress'),
    path('profile/', profile_view, name='profile'),
    path('api/profile/update/', update_profile_api, name='update_profile'),
    path('password-change/', CustomPasswordChangeView.as_view(), name='password_change'),
    
    # İngilizce / Standart Şifre Sıfırlama Rotaları
    path(
        'password-reset/',
        CustomPasswordResetView.as_view(),
        name='password_reset'
    ),
    path(
        'password-reset/done/',
        auth_views.PasswordResetDoneView.as_view(
            template_name='password/password_reset_done.html'
        ),
        name='password_reset_done'
    ),
    path(
        'password-reset/confirm/<uidb64>/<token>/',
        CustomPasswordResetConfirmView.as_view(
            template_name='password/password_reset_confirm.html',
            success_url=reverse_lazy('password_reset_complete')
        ),
        name='password_reset_confirm'
    ),
    path(
        'password-reset/complete/',
        auth_views.PasswordResetCompleteView.as_view(
            template_name='password/password_reset_complete.html'
        ),
        name='password_reset_complete'
    ),
# Şifre Sıfırlama Rotaları (Tamamen Türkçe ve Django'nun beklediği 'name' etiketleriyle)
    path(
        'sifremi-unuttum/',
        CustomPasswordResetView.as_view(),
        name='password_reset'
    ),
    path(
        'sifremi-unuttum/gonderildi/',
        auth_views.PasswordResetDoneView.as_view(
            template_name='password/password_reset_done.html'
        ),
        name='password_reset_done'
    ),
    path(
        'sifremi-unuttum/onayla/<uidb64>/<token>/',
        CustomPasswordResetConfirmView.as_view(
            template_name='password/password_reset_confirm.html',
            success_url=reverse_lazy('password_reset_complete')
        ),
        name='password_reset_confirm'
    ),
    path(
        'sifremi-unuttum/tamamlandi/',
        auth_views.PasswordResetCompleteView.as_view(
            template_name='password/password_reset_complete.html'
        ),
        name='password_reset_complete'
    ),
    path('ayarlar/', settings_view, name='settings'),
]

if settings.DEBUG:
    urlpatterns += static(
        settings.MEDIA_URL,
        document_root=settings.MEDIA_ROOT
    )