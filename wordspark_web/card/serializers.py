
from rest_framework import serializers
from .models import Category,Card,Deck,Quiz,QuizQuestion
from django.contrib.auth import get_user_model

User = get_user_model()

class UserProfileSerializer(serializers.ModelSerializer):
    class Meta:
        model = User
        fields = ['username', 'first_name', 'last_name', 'email', 'profile_image']
        # Email genelde bu ekrandan değişmez, salt okunur yapıyoruz.
        read_only_fields = ['email']
        
        
class CategorySerializer(serializers.ModelSerializer):
    class Meta:
        model = Category
        fields = [
            'id',
            'name',
            'icon_name',
        ]


class CardSerializer(serializers.ModelSerializer):
    is_favorited = serializers.BooleanField(read_only=True)

    class Meta:
        model = Card
        fields = [
            'id',
            'deck',
            'front',
            'back',
            'example_sentence',
            'tag',
            'created_at',
            'is_favorited',
        ]
        read_only_fields = [
            'created_at',
            'is_favorited',
        ]
        
class CardSummarySerializer(serializers.ModelSerializer):
    class Meta:
        model = Card
        fields = [
            'id',
            'front',
            'back',
        ]


class PreviewCardSerializer(serializers.ModelSerializer):
    class Meta:
        model = Card
        fields = [
            'id',
            'front',
            'back',
        ]
        

class DeckListSerializer(serializers.ModelSerializer):
    category = serializers.PrimaryKeyRelatedField(
        queryset=Category.objects.all()
    )
    card_count = serializers.IntegerField(read_only=True)
    is_favorited = serializers.BooleanField(read_only=True)
    is_owner = serializers.SerializerMethodField()
    
    class Meta:
        model = Deck
        fields = [
            'id',
            'title',
            'description',
            'category',
            'difficulty_level',
            'visibility',
            'creator',
            'created_at',
            'updated_at',
            'card_count',
            'is_owner',
            'is_favorited',
        ]
        read_only_fields = [
            'creator',
            'created_at',
            'updated_at',
            'is_owner',
            'card_count',
            'is_favorited',
        ]
    def get_is_owner(self, obj):
        return obj.creator_id == self.context['request'].user.id

    def to_representation(self, instance):
        representation = super().to_representation(instance)
        representation['category'] = CategorySerializer(
            instance.category
        ).data
        return representation
    

class DeckDetailSerializer(serializers.ModelSerializer):
    category = serializers.PrimaryKeyRelatedField(
        queryset=Category.objects.all()
    )
    card_count = serializers.IntegerField(read_only=True)
    is_favorited = serializers.BooleanField(read_only=True)
    creator_name = serializers.SerializerMethodField()
    estimated_time = serializers.SerializerMethodField()
    cards = serializers.SerializerMethodField()
    is_owner = serializers.SerializerMethodField()

    class Meta:
        model = Deck
        fields = [
            'id',
            'title',
            'description',
            'category',
            'difficulty_level',
            'visibility',
            'creator',
            'creator_name',
            'created_at',
            'updated_at',
            'card_count',
            'is_favorited',
            'estimated_time',
            'cards',
            'is_owner',
        ]
        read_only_fields = [
            'creator',
            'creator_name',
            'created_at',
            'updated_at',
            'card_count',
            'is_favorited',
            'is_owner',
            'estimated_time',
            'cards',
        ]
    def get_is_owner(self, obj):
        return obj.creator_id == self.context['request'].user.id

    def to_representation(self, instance):
        representation = super().to_representation(instance)
        representation['category'] = CategorySerializer(
            instance.category
        ).data
        return representation

    def get_creator_name(self, obj):
        if obj.creator:
            return obj.creator.first_name or obj.creator.username

        return None

    def get_estimated_time(self, obj):
        card_count = getattr(obj, 'card_count', 0)
        return round(card_count * 0.5)

    def get_cards(self, obj):
        cards = obj.cards.all()[:3]
        return PreviewCardSerializer(
            cards,
            many=True
        ).data
        
      
class QuizQuestionSerializer(serializers.ModelSerializer):
    class Meta:
        model = QuizQuestion
        fields = [
            'id',
            'question_text',
            'options',
        ]


class QuizSerializer(serializers.ModelSerializer):
    questions = QuizQuestionSerializer(many=True, read_only=True)

    class Meta:
        model = Quiz
        fields = [
            'id',
            'deck',
            'total_questions',
            'created_at',
            'completed_at',
            'questions',
        ]
        read_only_fields = [
            'id',
            'total_questions',
            'created_at',
            'completed_at',
            'questions',
        ]       