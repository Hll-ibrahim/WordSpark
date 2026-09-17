from django.db import models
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
