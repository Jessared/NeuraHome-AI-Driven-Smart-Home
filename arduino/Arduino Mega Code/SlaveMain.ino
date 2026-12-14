#define DEBUG true
#include "NeuraConfig.h"
#include <Arduino.h>
#include "PIRSensor.h"
#include "LightAutomation.h"
#include "GarageServo.h"
#include "GateServo.h"
#include "FingerprintSensor.h"

// === Module Instances ===
PIRSensor pirSensor;
LightAutomation lightAutomation;
GarageServo garageServo(9);   // Garage servo on pin 9
GateServo gateServo(10);      // Gate servo on pin 10
FingerprintSensor fingerprintSensor(Serial1, 0x27, 16, 2);

bool loggingEnabled = true;

void setup() {
    if (DEBUG) Serial.begin(115200);
    Serial1.begin(57600); // Fingerprint sensor
    Serial2.begin(9600);  // Communication with Uno (Master)

    if (DEBUG) while (!Serial);
    Serial.println("Mega Slave System Ready");

    pirSensor.init();
    lightAutomation.init();
    garageServo.begin();
    gateServo.begin();
    fingerprintSensor.init();

    Serial.println("Setup complete. Awaiting commands...");
}

void loop() {
    static String inputBuffer;
    
    while (Serial2.available()) {
        char c = Serial2.read();
        if (c == '\n') {
            inputBuffer.trim();
            if (inputBuffer.length() > 0) {
                if (DEBUG) Serial.println("Received from Uno: " + inputBuffer);

                if (inputBuffer.startsWith("{\"path\":")) {
                    int dataIndex = inputBuffer.indexOf("\"data\":");
                    if (dataIndex != -1) {
                        int startQuote = inputBuffer.indexOf('"', dataIndex + 6);
                        int endQuote = inputBuffer.lastIndexOf('"');
                        if (startQuote != -1 && endQuote != -1 && endQuote > startQuote) {
                            String cmd = inputBuffer.substring(startQuote + 1, endQuote);
                            cmd.replace("\\\"", "\"");
                            cmd.trim();
                            if (DEBUG) Serial.println("Parsed command from JSON: " + cmd);
                            handleCommand(cmd);
                        } else {
                            Serial.println("Malformed 'data' string.");
                        }
                    } else {
                        Serial.println("Missing 'data' field in Firebase JSON.");
                    }
                } else {
                    handleCommand(inputBuffer);
                }
            }
            inputBuffer = "";
        } else {
            inputBuffer += c;
        }
    }

    // Periodic tasks
    pirSensor.update();
    lightAutomation.update();
    garageServo.update();
    gateServo.update();
    fingerprintSensor.update();
}

void handleCommand(const String& commandLine) {
    int colonIndex = commandLine.indexOf(':');
    if (colonIndex == -1) {
        Serial2.println("{\"status\":\"ERR\",\"message\":\"Invalid format\"}");
        return;
    }

    String module = commandLine.substring(0, colonIndex);
    String cmd = commandLine.substring(colonIndex + 1);
    cmd.trim();

    // Shorthand aliases
    if (module == "g") module = "garage";
    else if (module == "l") module = "light";
    else if (module == "f") module = "fingerprint";
    else if (module == "p") module = "pir";

    String response = "";
    bool validCommand = true;

    if (module.equalsIgnoreCase("pir")) {
        response = pirSensor.handleCommand(cmd);
        if (response == "MOTION_DETECTED" && loggingEnabled)
            Serial2.println("{\"log\":\"Motion detected by PIR sensor\"}");
    }

    else if (module.equalsIgnoreCase("light")) {
        response = lightAutomation.handleCommand(cmd);
        if (loggingEnabled)
            Serial2.println("{\"log\":\"Light command executed → " + cmd + "\"}");
    }

    else if (module.equalsIgnoreCase("garage")) {
        response = garageServo.handleCommand(cmd);
        if (cmd.equalsIgnoreCase("open")) {
            Serial2.println("GARAGE_OPENED");
            if (loggingEnabled) Serial2.println("{\"log\":\"Garage opened\"}");
        } else if (cmd.equalsIgnoreCase("close")) {
            Serial2.println("GARAGE_CLOSED");
            if (loggingEnabled) Serial2.println("{\"log\":\"Garage closed\"}");
        }
    }

    else if (module.equalsIgnoreCase("gate")) {
        response = gateServo.handleCommand(cmd);
        if (cmd.equalsIgnoreCase("open")) {
            Serial2.println("GATE_OPENED");
            if (loggingEnabled) Serial2.println("{\"log\":\"Gate opened\"}");
        } else if (cmd.equalsIgnoreCase("close")) {
            Serial2.println("GATE_CLOSED");
            if (loggingEnabled) Serial2.println("{\"log\":\"Gate closed\"}");
        }
    }

    else if (module.equalsIgnoreCase("fingerprint")) {
        response = fingerprintSensor.handleCommand(cmd);
        if (response.startsWith("OK ID:")) {
            garageServo.handleCommand("open");
            Serial2.println("GARAGE_OPENED_BY_FINGERPRINT");
            if (loggingEnabled) Serial2.println("{\"log\":\"Garage opened via fingerprint\"}");
        } else if (response == "ERR No match") {
            Serial2.println("FINGERPRINT_DENIED");
            if (loggingEnabled) Serial2.println("{\"log\":\"Access denied by fingerprint\"}");
        }
    }

    else if (module.equalsIgnoreCase("all")) {
        if (cmd.equalsIgnoreCase("on")) {
            for (int i = 1; i <= 8; i++)
                lightAutomation.handleCommand("on " + String(i));
            response = "OK All lights ON";
            if (loggingEnabled) Serial2.println("{\"log\":\"All lights turned ON\"}");
        } else if (cmd.equalsIgnoreCase("off")) {
            for (int i = 1; i <= 8; i++)
                lightAutomation.handleCommand("off " + String(i));
            response = "OK All lights OFF";
            if (loggingEnabled) Serial2.println("{\"log\":\"All lights turned OFF\"}");
        } else {
            response = "ERR Unknown group command";
            validCommand = false;
        }
    }

    else if (module.equalsIgnoreCase("status")) {
        response = "OK Mega Slave is Active";
    }

    else if (module.equalsIgnoreCase("log")) {
        if (cmd.equalsIgnoreCase("on")) {
            loggingEnabled = true;
            response = "OK Logging Enabled";
        } else if (cmd.equalsIgnoreCase("off")) {
            loggingEnabled = false;
            response = "OK Logging Disabled";
        } else {
            response = "ERR Unknown log command";
            validCommand = false;
        }
    }

    else {
        response = "ERR Unknown module";
        validCommand = false;
    }

    // Final result back to Uno
    Serial2.println("{\"status\":\"" + String(validCommand ? "OK" : "ERR") +
                    "\",\"module\":\"" + module + "\",\"response\":\"" + response + "\"}");

    if (DEBUG) Serial.println("Handled: " + commandLine + " → " + response);
}
