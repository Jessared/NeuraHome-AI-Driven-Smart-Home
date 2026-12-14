#ifndef LIGHTAUTOMATION_H
#define LIGHTAUTOMATION_H

#include <Arduino.h>

class LightAutomation {
public:
    void init();
    void update();
    String handleCommand(const String& cmd);

private:
    static const int numLeds = 8;
    int ledPins[numLeds] = {22, 23, 24, 25, 26, 27, 28, 29};
};

#endif