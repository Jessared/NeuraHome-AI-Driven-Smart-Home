#ifndef PIR_SENSOR_H
#define PIR_SENSOR_H

#include <Arduino.h>
#include <DHT.h>

class PIRSensor {
public:
    void init();
    void update();
    String handleCommand(const String& cmd);

private:
    const int pirPin = 7;
    const int dhtPin = 6;
    const int dhtType = DHT22;
    DHT dht = DHT(dhtPin, dhtType);

    int pirState = LOW;
    float temperatureC = 0.0;
    float humidity = 0.0;
};

#endif