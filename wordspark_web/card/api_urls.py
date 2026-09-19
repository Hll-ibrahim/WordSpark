from rest_framework.routers import DefaultRouter
from .views import QuizViewSet,CategoryViewSet,DeckViewSet,CardViewSet

app_name = 'card_api'

router = DefaultRouter()

router.register(
    r'quizzes',
    QuizViewSet,
    basename='quiz'
)
router.register(
    r'categories',
    CategoryViewSet,
    basename='category'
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
urlpatterns = router.urls