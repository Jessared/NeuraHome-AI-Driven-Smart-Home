#ifndef GATE_SERVO_H
#define GATE_SERVO_H

#include <Servo.h>
#include <Arduino.h>

class GateServo {
public:
    GateServo(int pin);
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
    bool isMoving;
    unsigned long moveStartTime;
    const unsigned long moveDuration = 12000; // 12 seconds

    void attachIfNeeded();
};

#endif
