from django.contrib import admin

from .models import StudySession, UserDeckProgress, UserCardProgress, LearningActivity
admin.site.register(StudySession)
admin.site.register(UserDeckProgress)
admin.site.register(UserCardProgress)
admin.site.register(LearningActivity)
