# Küçük, güvenli taban
# Bu satır: “Image’ı hangi temel işletim sistemi üzerine kuracağım?”
#python:3.11-slim → içinde Python 3.11 yüklü, küçük boyutlu bir Debian türevi.
#Yani senin uygulaman Python ortamında hazır olacak, ek olarak Python kurmana gerek yok.
FROM python:3.11-slim

# Sistem bağımlılıkları gerekiyorsa burada eklenir
#Bu satır şimdilik yorum satırı.
#Eğer uygulaman numpy, opencv, psycopg2 gibi C tabanlı kütüphaneler istiyorsa, Linux’un derleyici araçlarını (build-essential) kurman gerekebilir.
#Örn: PostgreSQL’e bağlanacaksan libpq-dev gerekir.
#Şu an gerek yoksa yorumlu bırakabilirsin.

# RUN apt-get update && apt-get install -y --no-install-recommends build-essential && rm -rf /var/lib/apt/lists/*

# Çalışma klasörü
# Container’ın içinde /app adında bir klasör açar ve “çalışma dizini” olarak orayı seçer.
#Bundan sonra yapacağın tüm işlemler /app içinde olur.
#Tıpkı terminalde cd /app yapmışsın gibi.
WORKDIR /app

# Bağımlılıkları cache'ten faydalanmak için önce kopyala
# İki adım var:
#COPY requirements.txt . → Senin requirements.txt dosyanı host makineden alır, container içindeki /app/requirements.txt dosyasına kopyalar.
#RUN pip install ... → O dosyayı okuyup Python kütüphanelerini kurar (Flask, Gunicorn vs).
#Neden önce requirements.txt kopyalıyoruz?
#Çünkü Docker cache kullanır.
#Sen sadece kodunu değiştirirsen ama requirements.txt aynı kalırsa, bağımlılıkları tekrar kurmaz → build çok daha hızlı olur. 🚀
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Uygulama kodunu ekle
# Tüm kodunu container içindeki /app klasörüne kopyalar.
# Artık container içinde kodun hazır.
COPY . .

# Non-root kullanıcı (güvenlik)
# Güvenlik için root olmayan bir kullanıcı oluşturur ve uygulama dosyalarının sahibi yapar.
# Sonra o kullanıcıya geçer.
# Varsayılan olarak container’lar root (süper kullanıcı) olarak çalışır. Bu tehlikeli.
#useradd -m appuser → yeni bir kullanıcı oluştur.
#chown -R appuser /app → /app klasörünün sahibini bu kullanıcı yap.
#USER appuser → Bundan sonraki tüm işlemler artık bu kullanıcı ile yapılacak.
#✔ Güvenlik için çok önemli (eğer biri container’dan kaçarsa tüm makineyi ele geçirmesin diye).
RUN useradd -m appuser && chown -R appuser /app
USER appuser

# Ortam
#ENV PORT=8000 → Container içine PORT=8000 adında bir ortam değişkeni koyar. Kodun bunu okuyabilir.
#EXPOSE 8000 → “Bu container’ın 8000 portunda bir şey dinliyor” bilgisini belgeleme amaçlı yazar. (Aslında portu açmaz, sadece bilgi verir. Gerçek port açmayı docker run -p ile sen yaparsın.)
ENV PORT=8000
EXPOSE 8000

# Üretimde: gunicorn ile ayağa kalk
# (module:object = app:app)
# CMD [...] → Container ayağa kalkınca çalışacak komut.
#Burada Gunicorn ile Flask uygulamasını çalıştırıyoruz.
# Container çalıştığında hangi komut otomatik çalışsın? sorusunun cevabı.
#CMD → container başladığında çalıştırılacak default komut.
#Burada Gunicorn adlı bir Python WSGI sunucusu başlatılıyor. (Flask’ın kendi debug server’ı prod için uygun değil, o yüzden Gunicorn kullanıyoruz.)
#Parametreler:
#-w 2 → 2 worker process aç (daha çok CPU çekirdeği varsa artırabilirsin).
#-b 0.0.0.0:8000 → Tüm arayüzlerde 8000 portuna bağla (dışarıdan erişilebilsin).
#app:app → app.py dosyasının içindeki app objesini çalıştır. (module:object formatı).
#Yani: Container başladığında otomatik olarak “Flask uygulamanı Gunicorn ile 8000 portunda çalıştır” demek.
CMD ["gunicorn", "-w", "2", "-b", "0.0.0.0:8000", "app:app"]
# CMD ["sh", "-c", "gunicorn -w 2 -b 0.0.0.0:${PORT:-8000} app:app"]
# Yukarıdaki gibi de yazabilirsin, PORT ortam değişkeni varsa onu kullanır, yoksa 8000 kullanır.

"""
Ne değişti?

sh -c → Shell üzerinden komut çalıştırıyoruz, böylece $PORT ortam değişkeni yorumlanabiliyor.

${PORT:-8000} → “Eğer ortamda PORT değişkeni tanımlıysa onu kullan, yoksa varsayılan 8000’i kullan.”

Bu sayede:

Local’de → docker run -p 8000:8000 çalıştırırsan 8000’den kalkar.

DigitalOcean App Platform → Panel otomatik bir $PORT atar (genelde 8080), uygulaman o porta uyum sağlar.

Başka bir servis (Heroku, Render, Railway, Fly.io vs.) → Onların verdiği port değerine uyar.

"""