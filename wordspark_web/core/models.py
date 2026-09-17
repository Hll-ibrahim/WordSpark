from django.db import models
from django.contrib.auth.models import AbstractUser
from django.utils import timezone
from users.models import User

class Category(models.Model):
    name = models.CharField(max_length=100)
    icon_name = models.CharField(max_length=50, blank=True)

    def __str__(self):
        return self.name

class Deck(models.Model):
    VISIBILITY_CHOICES = [
        ('public', 'Public'),
        ('private', 'Private'),
    ]
    DIFFICULTY_CHOICES = [
        ('beginner', 'Beginner'),
        ('intermediate', 'Intermediate'),
        ('advanced', 'Advanced'),
    ]

    title = models.CharField(max_length=100)
    description = models.TextField(blank=True)
    category = models.ForeignKey(Category, on_delete=models.CASCADE, related_name='decks')
    difficulty_level = models.CharField(max_length=20, choices=DIFFICULTY_CHOICES, default='beginner')
    creator = models.ForeignKey(User, on_delete=models.SET_NULL, null=True, related_name='created_decks')
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)
    visibility = models.CharField(max_length=10, choices=VISIBILITY_CHOICES, default='public')
    is_active = models.BooleanField(default=True)

    class Meta:
        ordering = ['-created_at']

    def __str__(self):
        return self.title

class Card(models.Model):
    deck = models.ForeignKey(Deck, on_delete=models.CASCADE, related_name='cards')
    front = models.CharField(max_length=300)
    back = models.CharField(max_length=300)
    example_sentence = models.TextField(blank=True)
    tag = models.CharField(max_length=100, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return f"{self.front} - {self.back}"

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

class Quiz(models.Model):
    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name='quizzes')
    deck = models.ForeignKey(Deck, on_delete=models.CASCADE, related_name='quizzes', null=True, blank=True)
    total_questions = models.PositiveIntegerField()
    created_at = models.DateTimeField(auto_now_add=True)
    completed_at = models.DateTimeField(null=True, blank=True)

    def __str__(self):
        if self.deck:
            return f"{self.user.username} - {self.deck.title} Quiz"
        return f"{self.user.username} - Mixed Quiz"

class QuizQuestion(models.Model):
    quiz = models.ForeignKey(Quiz, on_delete=models.CASCADE, related_name='questions')
    card = models.ForeignKey(Card, on_delete=models.CASCADE, related_name='quiz_questions')
    question_text = models.CharField(max_length=500)
    correct_answer = models.CharField(max_length=300)
    options = models.JSONField()

    def __str__(self):
        return f"Question {self.id}"

class QuizAnswer(models.Model):
    quiz = models.ForeignKey(Quiz, on_delete=models.CASCADE, related_name='answers')
    question = models.ForeignKey(QuizQuestion, on_delete=models.CASCADE, related_name='answers')
    user_answer = models.CharField(max_length=300)
    is_correct = models.BooleanField()
    answered_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        constraints = [
            models.UniqueConstraint(fields=['quiz', 'question'], name='unique_quiz_question_answer')
        ]

    def __str__(self):
        return f"{self.quiz.user.username} - Question {self.question.id}"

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

