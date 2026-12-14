#include "GateServo.h"

GateServo::GateServo(int pin)
    : servoPin(pin), isAttached(false), currentAngle(0), isMoving(false), moveStartTime(0) {}

void GateServo::begin() {
    attachIfNeeded();
    servo.write(currentAngle);
}

void GateServo::update() {
    if (isMoving && millis() - moveStartTime >= moveDuration) {
        stop();  // Auto stop after duration
        isMoving = false;
        Serial.println("GateServo: Auto-stopped after moveDuration");
    }
}

String GateServo::handleCommand(const String& cmd) {
    if (cmd == "open") {
        Serial.println("GateServo: Received OPEN command");
        open();
        return "OK Opened";
    } else if (cmd == "close") {
        Serial.println("GateServo: Received CLOSE command");
        close();
        return "OK Closed";
    } else if (cmd == "stop") {
        stop();
        return "OK Stopped";
    } else if (cmd == "resume") {
        resume();
        return "OK Resumed";
    } else {
        return "ERR Unknown Command";
    }
}

void GateServo::open() {
    attachIfNeeded();
    servo.write(120);
    currentAngle = 120;
    moveStartTime = millis();
    isMoving = true;
    Serial.println("GateServo: Started OPEN");
}

void GateServo::close() {
    attachIfNeeded();
    servo.write(60);
    currentAngle = 60;
    moveStartTime = millis();
    isMoving = true;
    Serial.println("GateServo: Started CLOSE");
}

void GateServo::stop() {
    if (isAttached) {
        servo.detach();
        isAttached = false;
        isMoving = false;
        Serial.println("GateServo: Stopped (detached)");
    }
}

void GateServo::resume() {
    attachIfNeeded();
    servo.write(currentAngle);
    Serial.println("GateServo: Resumed at angle " + String(currentAngle));
}

void GateServo::attachIfNeeded() {
    if (!isAttached) {
        servo.attach(servoPin);
        isAttached = true;
        Serial.println("GateServo: Attached to pin " + String(servoPin));
    }
}
