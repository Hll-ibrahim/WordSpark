from django.db import models
from django.contrib.auth.models import AbstractUser
from django.utils import timezone

LANGUAGE_CHOICES = [
        ('TR', 'Turkish'),
        ('EN', 'English'),
        ('ES', 'Spanish'),
        ('FR', 'French'),
        ('DE', 'German'),
    ]

LEVEL_CHOICES = [
        ('A1', 'Beginner (A1)'),
        ('A2', 'Elementary (A2)'),
        ('B1', 'Intermediate (B1)'),
        ('B2', 'Upper Intermediate (B2)'),
        ('C1', 'Advanced (C1)'),
    ]

class User(AbstractUser):

    email = models.EmailField(unique=True)

    profile_image = models.ImageField(
        upload_to='profile_images/',
        blank=True,
        null=True
    )

    bio = models.TextField(
        max_length=300,
        blank=True
    )

    native_language = models.CharField(
        max_length=2,
        choices=LANGUAGE_CHOICES,
        default='TR'
    )

    total_xp = models.PositiveIntegerField(default=0)

    def __str__(self):
        return self.username
    
    
class UserTargetLanguage(models.Model):

    user = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name='target_languages'
    )

    language = models.CharField(
        max_length=2,
        choices=LANGUAGE_CHOICES
    )

    level = models.CharField(
        max_length=2,
        choices=LEVEL_CHOICES,
        default='A1'
    )

    class Meta:
        constraints = [
            models.UniqueConstraint(
                fields=['user', 'language'],
                name='unique_user_target_language'
            )
        ]

    def __str__(self):
        return f"{self.user.username} - {self.language} ({self.level})"
    
    
class UserLoginHistory(models.Model):
    user = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name='login_history'
    )

    login_date = models.DateField(
        default=timezone.localdate
    )
    logged_in = models.BooleanField(default=False)

    class Meta:
        constraints = [
            models.UniqueConstraint(
                fields=['user', 'login_date'],
                name='unique_user_login_date'
            )
        ]

    def __str__(self):
        return f"{self.user.username} - {self.login_date}-{self.logged_in}"


class Category(models.Model):

    name = models.CharField(
        max_length=100,
        help_text="Daily words, academic, business, travel, etc."
    )

    icon_name = models.CharField(
        max_length=50,
        blank=True
    )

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

    category = models.ForeignKey(
        Category,
        on_delete=models.CASCADE,
        related_name='decks'
    )

    difficulty_level = models.CharField(
        max_length=20,
        choices=DIFFICULTY_CHOICES,
        default='beginner'
    )

    creator = models.ForeignKey(
        User,
        on_delete=models.SET_NULL,
        null=True,
        related_name='created_decks'
    )

    created_at = models.DateTimeField(auto_now_add=True)

    updated_at = models.DateTimeField(auto_now=True)

    visibility = models.CharField(
        max_length=10,
        choices=VISIBILITY_CHOICES,
        default='public'
    )

    class Meta:
        ordering = ['-created_at']

    def __str__(self):
        return self.title


class Card(models.Model):

    deck = models.ForeignKey(
        Deck,
        on_delete=models.CASCADE,
        related_name='cards'
    )

    front = models.CharField(max_length=300)

    back = models.CharField(max_length=300)

    example_sentence = models.TextField(blank=True)

    tag = models.CharField(
        max_length=100,
        blank=True
    )

    created_at = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return f"{self.front} - {self.back}"


class UserDeckProgress(models.Model):

    user = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name='deck_progress'
    )

    deck = models.ForeignKey(
        Deck,
        on_delete=models.CASCADE,
        related_name='user_progress'
    )

    total_study_time = models.PositiveIntegerField(
        default=0,
        help_text="Study time in minutes."
    )

    last_studied_at = models.DateTimeField(
        null=True,
        blank=True
    )

    class Meta:
        constraints = [
            models.UniqueConstraint(
                fields=['user', 'deck'],
                name='unique_user_deck_progress'
            )
        ]

    def __str__(self):
        return f"{self.user.username} - {self.deck.title}"


class UserCardProgress(models.Model):

    user = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name='card_progress'
    )

    card = models.ForeignKey(
        Card,
        on_delete=models.CASCADE,
        related_name='user_progress'
    )

    repetition_level = models.PositiveIntegerField(
        default=0,
        help_text=(
            "Repetition level: "
            "0 = New, "
            "1 = 1 day, "
            "2 = 3 days, "
            "3 = 1 week, "
            "4 = 1 month."
        )
    )

    next_review_at = models.DateTimeField(
        default=timezone.now
    )

    repetition_count = models.PositiveIntegerField(
        default=0
    )

    last_studied_at = models.DateTimeField(
        null=True,
        blank=True
    )

    class Meta:
        constraints = [
            models.UniqueConstraint(
                fields=['user', 'card'],
                name='unique_user_card_progress'
            )
        ]

    def __str__(self):
        return (
            f"{self.user.username} - "
            f"{self.card.front} "
            f"(Level: {self.repetition_level})"
        )


class Quiz(models.Model):

    user = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name='quizzes'
    )

    deck = models.ForeignKey(
        Deck,
        on_delete=models.CASCADE,
        related_name='quizzes'
    )

    total_questions = models.PositiveIntegerField()
    
    created_at = models.DateTimeField(
        auto_now_add=True
    )

    completed_at = models.DateTimeField(
        null=True,
        blank=True
    )

    def __str__(self):
        return f"{self.user.username} - {self.deck.title} Quiz"


class QuizQuestion(models.Model):
    
    quiz = models.ForeignKey(
        Quiz,
        on_delete=models.CASCADE,
        related_name='questions'
    )
    
    card = models.ForeignKey(
        Card,
        on_delete=models.CASCADE,
        related_name='quiz_questions'
    )

    question_text = models.CharField(
        max_length=500
    )

    correct_answer = models.CharField(
        max_length=300
    )

    options = models.JSONField()

    def __str__(self):
        return f"Question {self.id}"


class QuizAnswer(models.Model):

    quiz = models.ForeignKey(
        Quiz,
        on_delete=models.CASCADE,
        related_name='answers'
    )

    question = models.ForeignKey(
        QuizQuestion,
        on_delete=models.CASCADE,
        related_name='answers'
    )

    user_answer = models.CharField(
        max_length=300
    )

    is_correct = models.BooleanField()

    answered_at = models.DateTimeField(
        auto_now_add=True
    )
    class Meta:
        constraints = [
            models.UniqueConstraint(
                fields=['quiz', 'question'],
                name='unique_quiz_question_answer'
            )
        ]

    def __str__(self):
        return (
            f"{self.quiz.user.username} - "
            f"Question {self.question.id}"
        )


class FavoriteDeck(models.Model):

    user = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name='favorite_decks'
    )

    deck = models.ForeignKey(
        Deck,
        on_delete=models.CASCADE,
        related_name='favorited_by'
    )

    class Meta:
        constraints = [
            models.UniqueConstraint(
                fields=['user', 'deck'],
                name='unique_user_deck_favorite'
            )
        ]

    def __str__(self):
        return f"{self.user.username} - {self.deck.title}"


class FavoriteCard(models.Model):

    user = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name='favorite_cards'
    )

    card = models.ForeignKey(
        Card,
        on_delete=models.CASCADE,
        related_name='favorited_by'
    )

    class Meta:
        constraints = [
            models.UniqueConstraint(
                fields=['user', 'card'],
                name='unique_user_card_favorite'
            )
        ]

    def __str__(self):
        return f"{self.user.username} - {self.card.front}"


class LearningActivity(models.Model):

    ACTIVITY_TYPES = [
        ('deck_completed', 'Deck Completed'),
        ('quiz_completed', 'Quiz Completed'),
        ('cards_learned', 'Cards Learned'),
    ]

    user = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name='activities'
    )

    activity_type = models.CharField(
        max_length=30,
        choices=ACTIVITY_TYPES
    )

    deck = models.ForeignKey(
        Deck,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='activities'
    )

    activity_at = models.DateTimeField(
        auto_now_add=True
    )

    details = models.JSONField(
        blank=True,
        default=dict
    )

    def __str__(self):
        return f"{self.user.username} - {self.activity_type}"


class UserSettings(models.Model):

    THEME_CHOICES = [
        ('light', 'Light'),
        ('dark', 'Dark'),
    ]

    user = models.OneToOneField(
        User,
        on_delete=models.CASCADE,
        related_name='settings'
    )

    theme = models.CharField(
        max_length=10,
        choices=THEME_CHOICES,
        default='light'
    )

    study_reminders = models.BooleanField(default=True)

    quiz_notifications = models.BooleanField(default=True)

    auto_card_transition = models.BooleanField(default=False)

    card_transition_duration = models.PositiveIntegerField(
        default=5,
        help_text="Duration in seconds."
    )

    sound_effects = models.BooleanField(default=True)

    card_pronunciations = models.BooleanField(default=True)

    def __str__(self):
        return f"{self.user.username} - Settings"
    
    
class EmailVerification(models.Model):

    user = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name='email_verifications'
    )

    code = models.CharField(max_length=6)

    created_at = models.DateTimeField(auto_now_add=True)

    expires_at = models.DateTimeField()

    verified_at = models.DateTimeField(
        null=True,
        blank=True
    )

    def __str__(self):
        return f"{self.user.username} - {self.created_at}"