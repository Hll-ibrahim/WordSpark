from django.contrib import admin
from card.models import  Category, Deck, Card
from users.models import User

admin.site.register(User)
admin.site.register(Category)
admin.site.register(Deck)
admin.site.register(Card)
