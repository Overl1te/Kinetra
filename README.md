<div align="center">

<img src="assets/icon/kinetra.png" alt="Kinetra Logo" width="120" height="120">

# Kinetra — Твой AI Фитнес-Тренер

![Flutter](https://img.shields.io/badge/Flutter-3.16%2B-02569B?logo=flutter)
![Dart](https://img.shields.io/badge/Dart-3.2%2B-0175C2?logo=dart)
![ML Kit](https://img.shields.io/badge/Google-ML%20Kit-green)
![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20iOS-lightgrey)
![License](https://img.shields.io/badge/license-%20%20GNU%20GPLv3%20-green)

**Умное приложение для тренировок с использованием компьютерного зрения и нейросетей.**
<br>
_Анализирует технику, считает повторения, ведет статистику._

[Особенности](#Особенности) • [Упражнения](#Упражнения) • [Установка](#Установка) • [Скачать](#Скачать)

</div>

---

## 📸 Скриншоты

...

<!-- | Главное Меню | Процесс Тренировки | История и Статистика |
|:---:|:---:|:---:|
| <img src="assets/screenshots/home.png" width="200"> | <img src="assets/screenshots/workout.png" width="200"> | <img src="assets/screenshots/history.png" width="200"> |
> *Примечание: Замените пути на свои скриншоты или удалите этот блок, пока их нет.* -->

---

## <div id="Особенности">✨ Особенности</div>

### 🧠 Искусственный Интеллект
- **Real-time Pose Detection** — Распознавание скелета и углов суставов в реальном времени (30 FPS).
- **On-Device ML** — Все вычисления происходят на телефоне. Интернет не нужен, данные никуда не отправляются.
- **Smart Feedback** — Приложение подсказывает голосом и вибрацией: "Выпрями спину", "Ниже!", "Вверх".

### 📊 Функционал
- **🗣️ Голосовой тренер** — Озвучивание счета и ошибок (Text-to-Speech).
- **📳 Тактильная отдача** — Вибрация при успешном повторении.
- **📈 История и Профиль** — Сохранение рекордов, подсчет общего количества повторений и календарь тренировок.
- **⚙️ Гибкие настройки** — Включение/выключение скелета, голоса и вибрации.
- **🌗 Темная тема** — Стильный UI в цветах Cyberpunk/Fitness.

---

## <div id="Упражнения">🏋️ Поддерживаемые упражнения</div>

Kinetra поддерживает 5 режимов тренировок с уникальной логикой подсчета:

| Упражнение | Иконка | Описание работы |
|:---|:---:|:---|
| **Приседания** | 🏋️ | Анализ угла колена. Требует опускания ниже 100° и полного выпрямления. |
| **Отжимания** | 💪 | Анализ локтей и плеч. Отслеживает нижнюю точку (грудь у пола) и выпрямление рук. |
| **Планка** | ⏱️ | Таймер запускается только при прямой спине. Если техника нарушена — таймер паузится. |
| **Jumping Jacks** | 🤸 | Кардио-режим. Отслеживает положение рук над головой и ширину ног. |
| **Выпады** | 🦶 | Анализ переднего колена. Считает шаги и возвращение в исходную позицию. |

---

## <div id="Установка">🚀 Установка и Сборка</div>

### Требования
- Flutter SDK >= 3.2.0
- Android Studio / VS Code
- Android устройсто (рекомендуется) или Эмулятор

### Запуск из исходников

1. **Клонировать репозиторий:**
   ```bash
   git clone [https://github.com/Overl1te/kinetra.git](https://github.com/Overl1te/kinetra.git)
   cd kinetra
   ``` 
2. **Установить зависимости:**
   ```bash
   flutter pub get
   ```
3. **Сгенерировать иконки (опционально):**
    ```Bash
    dart run flutter_launcher_icons
    ```
4. **Запустить на устройстве:**
    ```Bash
    flutter run
    ```
5. **📦 Сборка APK (Android)**

    Для создания оптимизированного файла (рекомендуется для ML Kit):
    ```Bash
    flutter build apk --split-per-abi
    ```
    Файлы будут находиться в build/app/outputs/flutter-apk/. Используйте app-arm64-v8a-release.apk для современных смартфонов.

---

## <div id="Скачать">📲 Скачать</div>

Перейдите в раздел [Releases](https://github.com/Overl1te/kinetra/releases), чтобы скачать последнюю версию APK.

## 🛠️ Технологический стек

- **Framework:** Flutter
- **AI/ML:** Google ML Kit Pose Detection
- **State Management:** Provider
- **Local Storage:** SharedPreferences
- **TTS:** Flutter TTS
- **Camera:** Camera Plugin

## 🤝 Контакты и Вклад

**📄 Лицензия**
- Этот проект распространяется под лицензией GNU GPL v3. См. файл LICENSE для получения дополнительной информации.

**🌟 Поддержка проекта**
- Если проект вам понравился, поставьте звезду ⭐ на GitHub!

**📞 Контакты**
- Автор: Overl1te
- [GitHub: @Overl1te](https://github.com/Overl1te)
- [Telegram channel](https://t.me/WayFullStack)
- [Email: Overl1teGithub@yandex.ru](mailto:Overl1teGithub@yandex.ru)

**💰 Поддержать проект**
- [Patreon](https://patreon.com/Overl1te)
- [Boosty](https://boosty.to/overl1te_game/donate)
- [Donationalerts](https://www.donationalerts.com/r/overl1te)

---

<div align="center">
<p>Сделано с ❤️ для сообщества разработчиков</p>
</div> 