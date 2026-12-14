# NeuraHome: AI-Driven Smart Home

NeuraHome is a smart-home prototype developed as an Integrated Design Project (IDP). A Flutter app and Firebase connect the user interface to Arduino-based hardware. The project also includes NeuraBot smart replies, voice commands, and a webcam-based car detector.

## Repository layout

| Folder | What's inside |
| --- | --- |
| [`flutter-app/`](flutter-app/) | Flutter source, assets, tests, and platform projects |
| [`arduino/`](arduino/) | Arduino Mega and Uno firmware |
| [`neurabot/`](neurabot/) | Smart-reply API and Rasa components |
| [`voice-command/`](voice-command/) | Voice-command scripts |
| [`car-detection/`](car-detection/) | Webcam detector, annotation converter, dataset, model weights, and an asset restore script |

## Getting started

### Flutter app

Start with the [Flutter setup notes](flutter-app/IMPORT_NOTES.md). They explain how to supply your own Firebase configuration, set the service URLs, and restore the Android Gradle wrapper before building.

### Car detection

From the repository root, restore the images and join the split model weights:

```bash
cd car-detection
python restore_assets.py
```

Then follow the [car detection setup guide](car-detection/README.md) to install dependencies and configure Firebase and the camera. The guide also identifies the original trained model.

## Status

This repository preserves the IDP prototype. The app and detector were not run or tested as part of the import. Firebase credentials, signing keys, local machine settings, and generated caches are not included. Some Arduino, NeuraBot, and voice-command files were left in Drive because they contain project-specific configuration.

## Original project files

- [NeuraHome Systems Codes](https://drive.google.com/drive/folders/1Z146M0NBDeDguvD6tZb5wE59EqM2vBES)
- [IDP Project folder](https://drive.google.com/drive/folders/1rQ3bJy_31RK8XwmqN_kBawK7W6dfMAn5)

The Drive links use the original sharing permissions.
