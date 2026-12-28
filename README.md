<div align="center">

# 📀 Interceptor

**Scansiona, analizza e confronta dischi e percorsi su Windows.**

[![Flutter](https://img.shields.io/badge/Flutter-3.4%2B-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.4%2B-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Platform](https://img.shields.io/badge/Platform-Windows-0078D4?logo=windows&logoColor=white)](https://www.microsoft.com/windows)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![GitHub issues](https://img.shields.io/github/issues/tuouser/interceptor)](https://github.com/tuouser/interceptor/issues)
[![GitHub stars](https://img.shields.io/github/stars/tuouser/interceptor?style=social)](https://github.com/tuouser/interceptor/stargazers)

</div>

---

## 📋 Panoramica

**Interceptor** è un'applicazione desktop Windows sviluppata in **Flutter** e **Dart** che permette di scansionare dischi o percorsi, visualizzare in tempo reale l'elenco dei file trovati, esportare il risultato in **PDF** e confrontare più scansioni per individuare **duplicati esatti o possibili**.

Il progetto nasce per offrire uno strumento leggero, veloce e completamente offline per l'analisi di grandi quantità di file su dischi locali o rimovibili.

---

## ✨ Funzionalità principali

- **Scansione ricorsiva** di dischi e cartelle con aggiornamento in tempo reale.
- **Visualizzazione istantanea** dei file con dettagli su dimensione, estensione e percorso.
- **Esportazione in PDF** con impaginazione professionale e anteprima integrata.
- **Confronto tra scansioni** per individuare duplicati:
  - Duplicati **esatti** (stesso nome, dimensione ed estensione).
  - Duplicati **possibili** (stesso nome ma dimensioni o estensioni diverse).
- **Verifica crittografica** tramite hash per confermare i duplicati sospetti.
- **Gestione progetti**: salvataggio, rinomina, eliminazione e riapertura delle scansioni.
- **Filtro per tipo di file** (video, immagini, generici) durante il confronto.
- **Drag & drop** di cartelle direttamente nella finestra dell'app.
- **Tema chiaro/scuro** con preferenza persistente.

---

## 📸 Screenshot

<div align="center">

| Home (dark) | PDF Preview |
|:---:|:---:|
| ![Home Screen](docs/screenshots/home_screen.png) | ![PDF Preview](docs/screenshots/pdf_preview.png) |

| HD / PATH |
|:---:|
| ![HD / PATH](docs/screenshots/hd_and_path.png) |

| Theme (dark&light) | Settings |
|:---:|:---:|
| ![Theme](docs/screenshots/light_theme.png) | ![Settings](docs/screenshots/settings.png) |

</div>

---


## 🧱 Stack tecnologico

| Componente | Tecnologia |
|------------|------------|
| **Framework UI** | [Flutter](https://flutter.dev) (Windows Desktop) |
| **Linguaggio** | [Dart](https://dart.dev) ≥ 3.4.0 |
| **State management** | [Provider](https://pub.dev/packages/provider) |
| **Persistenza locale** | [SharedPreferences](https://pub.dev/packages/shared_preferences) + file JSON |
| **Generazione PDF** | [pdf](https://pub.dev/packages/pdf) + [printing](https://pub.dev/packages/printing) |
| **Selezione file** | [file_picker](https://pub.dev/packages/file_picker) |
| **Finestra nativa** | [window_manager](https://pub.dev/packages/window_manager) |
| **Drag & drop** | [desktop_drop](https://pub.dev/packages/desktop_drop) |
| **Hash crittografici** | [crypto](https://pub.dev/packages/crypto) |
| **Utility dischi Windows** | [windows_disk_utils](https://pub.dev/packages/windows_disk_utils) |

---

## 📥 Download
L'applicazione è portatile non devi installare nulla. Scarica - Esegui - Fatto!!

⚠️ Importante: Devi scaricare 7zip per poter scaricare il contenuto del file, perchè necessita di doppia estrazione. 
- 1° Estrai con ZIP (semplice)
- 2° Estrai il contenuto con 7zip

---

## 🚀 Installazione e avvio

### Requisiti

- **Flutter SDK** ≥ 3.4.0 ([installazione](https://docs.flutter.dev/get-started/install/windows))
- **Windows 10/11** (64-bit)
- **Visual Studio 2022** con il carico di lavoro "Sviluppo di app desktop con C++" (per la compilazione nativa)

### Passaggi

```bash
# 1. Clona la repository
git clone https://github.com/tuouser/interceptor.git
cd interceptor

# 2. Scarica le dipendenze
flutter pub get

# 3. Avvia l'app in modalità debug
flutter run -d windows

# 4. (Opzionale) Compila una release
flutter build windows --release
