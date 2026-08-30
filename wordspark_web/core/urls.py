from django.urls import path
from .views import (
    dashboard_view,
    RegisterView,
    UserLoginView,
    VerifyEmailView,
    ResendVerificationCodeView,
    UserLogoutView,
    
    my_decks_view,
    create_deck_view,
    learn_view,
    deck_detail_view,
    flashcard_view,
    deck_summary_view,
    quiz_question_view,
    quiz_summary_view,
    create_card_view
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
    path('deck/detail/', deck_detail_view, name='deck_detail'),
    path('deck/flashcard/', flashcard_view, name='flashcard'),
    path('deck/summary/', deck_summary_view, name='deck_summary'),
    path('quiz/question/', quiz_question_view, name='quiz_question'),
    path('quiz/summary/', quiz_summary_view, name='quiz_summary'),
    path('deck/card/create/', create_card_view, name='create_card'),
    path('deck/card/create/<int:deck_id>/', create_card_view, name='create_card_with_id'),
]