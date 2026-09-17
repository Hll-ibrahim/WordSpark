from django.urls import path
from . import views
from django.conf import settings
from django.conf.urls.static import static
from django.contrib.auth import views as auth_views
from django.urls import path, reverse_lazy
from .views import (
    dashboard_view,
    admin_dashboard_view,
    admin_users_view,
    admin_decks_view,
    admin_deck_detail_view,
    admin_user_edit_view,
    admin_user_delete_view,
    admin_deck_edit_view,
    admin_deck_delete_view,
    admin_card_edit_view,
    admin_card_delete_view,
    RegisterView,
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
    activity_detail_view,
    profile_view,
    update_profile_api,
    settings_view,
    CustomPasswordChangeView,
    CustomPasswordResetConfirmView,
    CustomPasswordResetView,
)

urlpatterns = [
    path('', dashboard_view, name='dashboard'), 
    path('admin-panel/', admin_dashboard_view, name='admin_dashboard'),
    path('admin-panel/users/', admin_users_view, name='admin_users'),
    path('admin-panel/decks/', admin_decks_view, name='admin_decks'),
    path('admin-panel/decks/<int:pk>/', admin_deck_detail_view, name='admin_deck_detail'),
    path('admin-panel/users/<int:pk>/edit/', admin_user_edit_view, name='admin_user_edit'),
    path('admin-panel/users/<int:pk>/delete/', admin_user_delete_view, name='admin_user_delete'),
    path('admin-panel/decks/<int:pk>/edit/', admin_deck_edit_view, name='admin_deck_edit'),
    path('admin-panel/decks/<int:pk>/delete/', admin_deck_delete_view, name='admin_deck_delete'),
    path('admin-panel/cards/<int:pk>/edit/',admin_card_edit_view,name='admin_card_edit'),
    path('admin-panel/cards/<int:pk>/delete/',admin_card_delete_view,name='admin_card_delete'),
    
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
    path('aktivite-detayi/<int:activity_id>/', activity_detail_view, name='activity_detail'),
    path('profile/', profile_view, name='profile'),
    path('api/profile/update/', update_profile_api, name='update_profile'),
    
]

if settings.DEBUG:
    urlpatterns += static(
        settings.MEDIA_URL,
        document_root=settings.MEDIA_ROOT
    )