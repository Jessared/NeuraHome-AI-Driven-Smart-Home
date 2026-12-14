#include "GarageServo.h"

GarageServo::GarageServo(int pin)
    : servoPin(pin), currentAngle(0), isAttached(false) {}

void GarageServo::begin() {
    servo.attach(servoPin);
    servo.write(currentAngle);
    isAttached = true;
}

void GarageServo::update() {
    // Optional future logic
}

String GarageServo::handleCommand(const String& cmd) {
    if (cmd == "open") {
        open();
        return "OK Opened";
    } else if (cmd == "close") {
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

void GarageServo::open() {
    attachIfNeeded();
    for (int angle = currentAngle; angle <= 100; angle++) {
        servo.write(angle);
        delay(5);
    }
    currentAngle = 100;
}

void GarageServo::close() {
    attachIfNeeded();
    for (int angle = currentAngle; angle >= 0; angle--) {
        servo.write(angle);
        delay(15);
    }
    currentAngle = 0;
}

void GarageServo::stop() {
    servo.detach();
    isAttached = false;
}

void GarageServo::resume() {
    attachIfNeeded();
    servo.write(currentAngle);
}

void GarageServo::attachIfNeeded() {
    if (!isAttached) {
        servo.attach(servoPin);
        isAttached = true;
    }
}