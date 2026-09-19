from rest_framework import viewsets
from rest_framework.permissions import IsAuthenticated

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