from django.db import models
from django.utils import timezone

from users.models import User
# Örnek: Modeller başka bir app içindeyse
from core.models import Deck, Card
# Create your models here.

class UserDeckProgress(models.Model):
    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name='deck_progress')
    deck = models.ForeignKey(Deck, on_delete=models.CASCADE, related_name='user_progress')
    total_study_time = models.PositiveIntegerField(default=0)
    last_studied_at = models.DateTimeField(null=True, blank=True)

    class Meta:
        constraints = [
            models.UniqueConstraint(fields=['user', 'deck'], name='unique_user_deck_progress')
        ]

    def __str__(self):
        return f"{self.user.username} - {self.deck.title}"

class UserCardProgress(models.Model):
    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name='card_progress')
    card = models.ForeignKey(Card, on_delete=models.CASCADE, related_name='user_progress')
    repetition_level = models.PositiveIntegerField(default=0)
    next_review_at = models.DateTimeField(default=timezone.now)
    repetition_count = models.PositiveIntegerField(default=0)
    last_studied_at = models.DateTimeField(null=True, blank=True)

    class Meta:
        constraints = [
            models.UniqueConstraint(fields=['user', 'card'], name='unique_user_card_progress')
        ]

    def __str__(self):
        return f"{self.user.username} - {self.card.front} (Level: {self.repetition_level})"
    

class FavoriteDeck(models.Model):
    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name='favorite_decks')
    deck = models.ForeignKey(Deck, on_delete=models.CASCADE, related_name='favorited_by')

    class Meta:
        constraints = [
            models.UniqueConstraint(fields=['user', 'deck'], name='unique_user_deck_favorite')
        ]

    def __str__(self):
        return f"{self.user.username} - {self.deck.title}"

class FavoriteCard(models.Model):
    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name='favorite_cards')
    card = models.ForeignKey(Card, on_delete=models.CASCADE, related_name='favorited_by')

    class Meta:
        constraints = [
            models.UniqueConstraint(fields=['user', 'card'], name='unique_user_card_favorite')
        ]

    def __str__(self):
        return f"{self.user.username} - {self.card.front}"

class LearningActivity(models.Model):
    ACTIVITY_TYPES = [
        ('deck_completed', 'Deck Completed'),
        ('quiz_completed', 'Quiz Completed'),
        ('cards_learned', 'Cards Learned'),
    ]
    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name='activities')
    activity_type = models.CharField(max_length=30, choices=ACTIVITY_TYPES)
    deck = models.ForeignKey(Deck, on_delete=models.SET_NULL, null=True, blank=True, related_name='activities')
    activity_at = models.DateTimeField(auto_now_add=True)
    details = models.JSONField(blank=True, default=dict)

    def __str__(self):
        return f"{self.user.username} - {self.activity_type}"


class StudySession(models.Model):
    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name='study_sessions')
    deck = models.ForeignKey(Deck, on_delete=models.CASCADE)
    duration_minutes = models.IntegerField(default=0)
    duration_seconds = models.IntegerField(default=0)
    success_rate = models.FloatField(default=0.0)
    cards_learned = models.IntegerField(default=0)
    created_at = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return f"{self.user.username} - {self.deck.title} - {self.created_at.strftime('%d.%m.%Y')}"
