// =======================
// GarageServo.h
// =======================
#ifndef GARAGE_SERVO_H
#define GARAGE_SERVO_H

#include <Servo.h>
#include <Arduino.h>

class GarageServo {
public:
    GarageServo(int pin);
    void begin();
    void update();
    String handleCommand(const String& cmd);
    void open();
    void close();
    void stop();
    void resume();

private:
    Servo servo;
    int servoPin;
    int currentAngle;
    bool isAttached;
    void attachIfNeeded();
};

#endif