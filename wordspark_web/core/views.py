from django.shortcuts import render
from django.contrib.auth.decorators import login_required
from .models import LearningActivity, UserCardProgress, QuizAnswer

@login_required(login_url='/admin/login/') # Eğer kullanıcı giriş yapmamışsa admin paneline yönlendirir
def dashboard_view(request):
    user = request.user

    # 1. Tamamlanan Desteler
    # LearningActivity tablosundan kullanıcının bitirdiği desteleri sayıyoruz
    tamamlanan_deste_sayisi = LearningActivity.objects.filter(
        user=user, 
        activity_type='deck_completed'
    ).count()

    # 2. Öğrenilen Kartlar
    # Repetition_level'ı 0'dan büyük olanları (yani en az 1 kez çalışılmış) sayıyoruz
    ogrenilen_kart_sayisi = UserCardProgress.objects.filter(
        user=user, 
        repetition_level__gt=0
    ).count()

    # 3. Ortalama Quiz Başarısı
    # Kullanıcının çözdüğü tüm soruları ve doğru cevaplarını çekiyoruz
    toplam_cevap = QuizAnswer.objects.filter(quiz__user=user).count()
    dogru_cevap = QuizAnswer.objects.filter(quiz__user=user, is_correct=True).count()
    
    if toplam_cevap > 0:
        ortalama_basari = int((dogru_cevap / toplam_cevap) * 100)
    else:
        ortalama_basari = 0 # Eğer hiç quiz çözülmediyse %0 döner

    context = {
        'kullanici_adi': user.username,
        'tamamlanan_deste': tamamlanan_deste_sayisi,
        'ogrenilen_kart': ogrenilen_kart_sayisi,
        'ortalama_basari': ortalama_basari,
    }
    return render(request, 'dashboard.html', context)