#include "PIRSensor.h"

void PIRSensor::init() {
    pinMode(pirPin, INPUT);
    dht.begin();
}

void PIRSensor::update() {
    pirState = digitalRead(pirPin);
    temperatureC = dht.readTemperature();
    humidity = dht.readHumidity();
}

String PIRSensor::handleCommand(const String& cmd) {
    if (cmd.equalsIgnoreCase("status")) {
        update();
        String motion = (pirState == HIGH ? "HIGH" : "LOW");
        String tempStr = isnan(temperatureC) ? "ERR" : String(temperatureC, 1);
        String humStr = isnan(humidity) ? "ERR" : String(humidity, 1);
        return "OK PIR:" + motion + " TEMP:" + tempStr + " HUM:" + humStr;
    } else {
        return "ERR Unknown PIR command";
    }
}