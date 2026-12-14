#include "LightAutomation.h"

void LightAutomation::init() {
    for (int i = 0; i < numLeds; i++) {
        pinMode(ledPins[i], OUTPUT);
        digitalWrite(ledPins[i], HIGH);  // LEDs OFF initially
    }
}

void LightAutomation::update() {
    // No continuous update needed for static LED control
}

String LightAutomation::handleCommand(const String& cmd) {
    // === Handle "on all" and "off all" ===
    if (cmd.equalsIgnoreCase("on all")) {
        for (int i = 0; i < numLeds; i++) {
            digitalWrite(ledPins[i], LOW);  // LED ON
        }
        return "OK All LEDs ON";
    } 
    else if (cmd.equalsIgnoreCase("off all")) {
        for (int i = 0; i < numLeds; i++) {
            digitalWrite(ledPins[i], HIGH);  // LED OFF
        }
        return "OK All LEDs OFF";
    }

    // === Handle "on 1", "off 2", etc. ===
    int spaceIndex = cmd.indexOf(' ');
    if (spaceIndex == -1) {
        return "ERR Invalid command format";
    }

    String action = cmd.substring(0, spaceIndex);
    String numStr = cmd.substring(spaceIndex + 1);
    int ledNum = numStr.toInt();

    if (ledNum < 1 || ledNum > numLeds) {
        return "ERR LED number must be 1 to 8";
    }

    int pin = ledPins[ledNum - 1];

    if (action.equalsIgnoreCase("on")) {
        digitalWrite(pin, LOW);
        return "OK LED " + String(ledNum) + " ON";
    } 
    else if (action.equalsIgnoreCase("off")) {
        digitalWrite(pin, HIGH);
        return "OK LED " + String(ledNum) + " OFF";
    } 
    else {
        return "ERR Unknown action '" + action + "'";
    }
}