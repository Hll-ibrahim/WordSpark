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

ROLE_CHOICES = [
    ('student', 'Öğrenci'),
    ('teacher', 'Öğretmen'),
    ('admin', 'Yönetici'),
]

LEVEL_CHOICES = [
    ('A1', 'Beginner (A1)'),
    ('A2', 'Elementary (A2)'),
    ('B1', 'Intermediate (B1)'),
    ('B2', 'Upper Intermediate (B2)'),
    ('C1', 'Advanced (C1)'),
]
# Create your models here.
class User(AbstractUser):
    email = models.EmailField(unique=True)
    profile_image = models.ImageField(upload_to='profile_images/', blank=True, null=True)
    bio = models.TextField(max_length=300, blank=True)
    native_language = models.CharField(max_length=2, choices=LANGUAGE_CHOICES, default='TR')
    role = models.CharField(max_length=20, choices=ROLE_CHOICES, default='student')
    total_xp = models.PositiveIntegerField(default=0)

    def __str__(self):
        return self.username

class UserTargetLanguage(models.Model):
    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name='target_languages')
    language = models.CharField(max_length=2, choices=LANGUAGE_CHOICES)
    level = models.CharField(max_length=2, choices=LEVEL_CHOICES, default='A1')

    class Meta:
        constraints = [
            models.UniqueConstraint(fields=['user', 'language'], name='unique_user_target_language')
        ]

    def __str__(self):
        return f"{self.user.username} - {self.language} ({self.level})"

class UserLoginHistory(models.Model):
    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name='login_history')
    login_date = models.DateField(default=timezone.localdate)
    logged_in = models.BooleanField(default=False)

    class Meta:
        constraints = [
            models.UniqueConstraint(fields=['user', 'login_date'], name='unique_user_login_date')
        ]

    def __str__(self):
        return f"{self.user.username} - {self.login_date}-{self.logged_in}"


class UserSettings(models.Model):
    THEME_CHOICES = [
        ('light', 'Açık'),
        ('dark', 'Koyu')
    ]

    user = models.OneToOneField(User, on_delete=models.CASCADE, related_name='settings')
    theme = models.CharField(max_length=10, choices=THEME_CHOICES, default='light')
    study_reminders = models.BooleanField(default=True)
    quiz_notifications = models.BooleanField(default=True)
    auto_card_transition = models.BooleanField(default=False)
    transition_duration = models.IntegerField(default=5)  
    shuffle_cards = models.BooleanField(default=True)
    sound_effects = models.BooleanField(default=True)
    pronunciations = models.BooleanField(default=True)

    def __str__(self):
        return f"{self.user.username} Ayarları"

class EmailVerification(models.Model):
    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name='email_verifications')
    code = models.CharField(max_length=6)
    created_at = models.DateTimeField(auto_now_add=True)
    expires_at = models.DateTimeField()
    verified_at = models.DateTimeField(null=True, blank=True)

    def __str__(self):
        return f"{self.user.username} - {self.created_at}"
