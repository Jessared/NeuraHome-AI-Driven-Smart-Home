#include "FingerprintSensor.h"

FingerprintSensor::FingerprintSensor(HardwareSerial& serialPort, uint8_t lcdAddr, uint8_t lcdCols, uint8_t lcdRows)
: hwSerial(serialPort), finger(&hwSerial), lcd(lcdAddr, lcdCols, lcdRows) {}

void FingerprintSensor::init() {
    lcd.begin(16, 2);
    lcd.backlight();
    lcd.clear();
    lcd.setCursor(0, 0);
    lcd.print("Welcome to");
    lcd.setCursor(0, 1);
    lcd.print("NeuraHome System");

    finger.begin(57600);
    delay(5);

    unsigned long start = millis();
    while (!finger.verifyPassword()) {
        lcd.setCursor(0, 1);
        lcd.print("Sensor FAIL     ");
        if (millis() - start > 5000) {
            Serial.println("Fingerprint sensor not found, skipping init.");
            return;
        }
        delay(500);
    }

    Serial.println("Fingerprint sensor ready.");
}

void FingerprintSensor::update() {
    // No periodic updates needed
}

void FingerprintSensor::showMessage(const String& line1, const String& line2, unsigned long delayMs) {
    lcd.clear();
    lcd.setCursor(0, 0);
    lcd.print(line1);
    if (line2.length() > 0) {
        lcd.setCursor(0, 1);
        lcd.print(line2);
    }

    delay(delayMs);
    lcd.clear();
    lcd.setCursor(0, 0);
    lcd.print("Welcome to");
    lcd.setCursor(0, 1);
    lcd.print("NeuraHome System");

    delay(5000);
    lcd.clear();
}

uint8_t FingerprintSensor::getFingerprintID() {
    uint8_t p = finger.getImage();
    if (p != FINGERPRINT_OK) return p;

    p = finger.image2Tz();
    if (p != FINGERPRINT_OK) return p;

    p = finger.fingerSearch();
    return p;
}

String FingerprintSensor::handleCommand(const String& cmd) {
    if (cmd.equalsIgnoreCase("scan")) {
        lcd.clear();
        lcd.setCursor(0, 0);
        lcd.print("Place Finger...");

        // Wait for finger to be placed (with timeout)
        unsigned long start = millis();
        while (finger.getImage() != FINGERPRINT_OK) {
            if (millis() - start > 10000) {  // 10-second timeout
                showMessage("Timeout", "Try Again", 2000);
                return "ERR Timeout waiting for finger";
            }
            delay(100);
        }

        // Finger detected
        uint8_t p = finger.image2Tz();
        if (p != FINGERPRINT_OK) {
            showMessage("Read Failed", "", 2000);
            return "ERR image2Tz failed";
        }

        p = finger.fingerSearch();
        if (p != FINGERPRINT_OK) {
            showMessage("Access Denied", "", 2000);
            return "ERR No match";
        }

        int id = finger.fingerID;
        int confidence = finger.confidence;

        String userMsg;
        switch (id) {
            case 1: userMsg = "Welcome Mr Hifzhan"; break;
            case 2: userMsg = "Welcome Mr Amsyar"; break;
            case 3: userMsg = "Welcome Mr Jess"; break;
            case 4: userMsg = "Welcome Mr Airis"; break;
            default: userMsg = "Welcome User " + String(id); break;
        }

        showMessage("Access Approved", userMsg, 3000);
        return "OK ID:" + String(id) + " Conf:" + String(confidence);
    } else {
        return "ERR Unknown fingerprint command";
    }
}

bool FingerprintSensor::scanAndTriggerGarage(int &fingerID) {
    lcd.clear();
    lcd.setCursor(0, 0);
    lcd.print("Place Finger...");

    unsigned long start = millis();
    while (finger.getImage() != FINGERPRINT_OK) {
        if (millis() - start > 10000) {
            showMessage("Timeout", "Try Again", 2000);
            return false;
        }
        delay(100);
    }

    uint8_t p = finger.image2Tz();
    if (p != FINGERPRINT_OK) {
        showMessage("Read Failed", "", 2000);
        return false;
    }

    p = finger.fingerSearch();
    if (p != FINGERPRINT_OK) {
        showMessage("Access Denied", "", 2000);
        return false;
    }

    fingerID = finger.fingerID;
    String userMsg = "User ID: " + String(fingerID);
    showMessage("Access Granted", userMsg, 3000);
    return true;
}