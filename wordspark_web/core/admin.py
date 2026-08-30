from django.contrib import admin
from .models import User, Category, Deck, Card

admin.site.register(User)
admin.site.register(Category)
admin.site.register(Deck)
admin.site.register(Card)