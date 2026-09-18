from django.urls import path
from . import views
from django.conf import settings
from django.conf.urls.static import static
from django.contrib.auth import views as auth_views
from django.urls import path, reverse_lazy 
from .views import (
    my_decks_view,
    create_deck_view,
    learn_view,
    deck_detail_view,
    flashcard_view,
    deck_summary_view,
    quiz_question_view,
    quiz_summary_view,
    create_card_view,
    profile_view,
    update_profile_api,
    dashboard_view,
    QuizViewSet,
    DeckViewSet,
    CardViewSet,
)
from rest_framework.routers import DefaultRouter

app_name = 'card'

router = DefaultRouter()

router.register(
    r'quizzes',
    QuizViewSet,
    basename='quiz'
)


router.register(
    r'decks',
    DeckViewSet,
    basename='deck'
)

router.register(
    r'cards',
    CardViewSet,
    basename='card'
)


urlpatterns = router.urls + [
    path('', dashboard_view, name='home'),
    path('my-decks/', my_decks_view, name='my_decks'),
    path('deck/create/', create_deck_view, name='create_deck'),
    path('learn/', learn_view, name='learn'),
    path('deck/detail/<int:pk>/', deck_detail_view, name='deck_detail'),
    path('deck/flashcard/<int:deck_id>/', flashcard_view, name='flashcard'),
    path('deck/flashcard/<int:deck_id>/unknown/', flashcard_view, {'only_unknown': True}, name='flashcard_unknown'),
    path('deck/summary/<int:deck_id>/', deck_summary_view, name='deck_summary'),
    path('quiz/question/', quiz_question_view, name='quiz_question'),
    path('quiz/summary/', quiz_summary_view, name='quiz_summary'),
    path('deck/card/create/<int:deck_id>/', create_card_view, name='create_card_with_id'),
     path('profile/', profile_view, name='profile'),
    path('api/profile/update/', update_profile_api, name='update_profile'),
        
]
if settings.DEBUG:
    urlpatterns += static(
        settings.MEDIA_URL,
        document_root=settings.MEDIA_ROOT
    )

   