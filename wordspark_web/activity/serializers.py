from rest_framework import serializers

from .models import FavoriteDeck, FavoriteCard
from .models import UserDeckProgress, UserCardProgress, LearningActivity, StudySession

class FavoriteDeckSerializer(serializers.ModelSerializer):
    class Meta:
        model = FavoriteDeck
        fields = [
            'id',
            'user',
            'deck',
        ]
        read_only_fields = [
            'user',
        ]
   
class FavoriteDeckListSerializer(serializers.ModelSerializer):
    deck_id = serializers.IntegerField(source='deck.id', read_only=True)
    title = serializers.CharField(source='deck.title', read_only=True)
    difficulty_level = serializers.CharField(
        source='deck.difficulty_level',
        read_only=True
    )
    card_count = serializers.IntegerField(read_only=True)

    class Meta:
        model = FavoriteDeck
        fields = [
            'id',
            'deck_id',
            'title',
            'difficulty_level',
            'card_count',
        ]
        
class FavoriteCardListSerializer(serializers.ModelSerializer):
    card_id = serializers.IntegerField(source='card.id', read_only=True)
    front = serializers.CharField(source='card.front', read_only=True)
    back = serializers.CharField(source='card.back', read_only=True)
    deck_name = serializers.CharField(
        source='card.deck.title',
        read_only=True
    )

    class Meta:
        model = FavoriteCard
        fields = [
            'id',
            'card_id',
            'front',
            'back',
            'deck_name',
        ]
        
class FavoriteCardSerializer(serializers.ModelSerializer):
    class Meta:
        model = FavoriteCard
        fields = [
            'id',
            'user',
            'card',
        ]
        read_only_fields = [
            'user',
        ]

class UserDeckProgressSerializer(serializers.ModelSerializer):
    deck_title = serializers.CharField(source='deck.title', read_only=True)

    class Meta:
        model = UserDeckProgress
        fields = ['id', 'user', 'deck', 'deck_title', 'total_study_time', 'last_studied_at']
        read_only_fields = ['user']

class UserCardProgressSerializer(serializers.ModelSerializer):
    card_front = serializers.CharField(source='card.front', read_only=True)

    class Meta:
        model = UserCardProgress
        fields = ['id', 'user', 'card', 'card_front', 'repetition_level', 'next_review_at', 'repetition_count', 'last_studied_at']
        read_only_fields = ['user']

class LearningActivitySerializer(serializers.ModelSerializer):
    deck_title = serializers.CharField(source='deck.title', read_only=True)

    class Meta:
        model = LearningActivity
        fields = ['id', 'user', 'activity_type', 'deck', 'deck_title', 'activity_at', 'details']
        read_only_fields = ['user', 'activity_at']

class StudySessionSerializer(serializers.ModelSerializer):
    deck_title = serializers.CharField(source='deck.title', read_only=True)

    class Meta:
        model = StudySession
        fields = ['id', 'user', 'deck', 'deck_title', 'duration_minutes', 'duration_seconds', 'success_rate', 'cards_learned', 'created_at']
        read_only_fields = ['user', 'created_at']