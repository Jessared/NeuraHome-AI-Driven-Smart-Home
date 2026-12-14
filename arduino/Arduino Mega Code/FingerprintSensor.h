#ifndef FINGERPRINT_SENSOR_H
#define FINGERPRINT_SENSOR_H

#include <Arduino.h>
#include <Adafruit_Fingerprint.h>
#include <LiquidCrystal_I2C.h>

class FingerprintSensor {
public:
    FingerprintSensor(HardwareSerial& serialPort, uint8_t lcdAddr, uint8_t lcdCols, uint8_t lcdRows);
    void init();
    void update();
    String handleCommand(const String& cmd);
    bool scanAndTriggerGarage(int &fingerID);

    // ✅ Enroll and clear functions
    void clearAllFingerprints();
    bool enrollFingerprint(uint8_t id);

private:
    HardwareSerial& hwSerial;
    Adafruit_Fingerprint finger;
    LiquidCrystal_I2C lcd;

    void showMessage(const String& line1, const String& line2 = "", unsigned long delayMs = 2000);
    uint8_t getFingerprintID();
};

#endif
