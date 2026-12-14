#include <WiFiS3.h>
#include <WiFiSSLClient.h>
#include <ArduinoHttpClient.h>

// WiFi credentials
const char ssid[] = "Jessared";
const char pass[] = "adibgay123";

// Firebase
const char firebaseHost[] = "neurahome-45f76-default-rtdb.asia-southeast1.firebasedatabase.app";
const int httpsPort = 443;

WiFiSSLClient sslClient;
HttpClient httpClient = HttpClient(sslClient, firebaseHost, httpsPort);

// Optional LED
const int ledPin = 13;

// State tracking
String lastGateState = "";
bool lastLightState = false;

void connectToWiFi() {
  Serial.print("Connecting to WiFi...");
  WiFi.begin(ssid, pass);

  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
    Serial.print(".");
  }

  while (WiFi.localIP() == INADDR_NONE) {
    Serial.println("Waiting for valid IP...");
    delay(500);
  }

  Serial.println("\n✅ Connected!");
  Serial.print("Connected to WiFi: ");
  Serial.println(ssid);
  Serial.print("IP Address: ");
  Serial.println(WiFi.localIP());

  digitalWrite(ledPin, HIGH);
}

void sendToFirebase(String path, String jsonData) {
  Serial.print("Sending to ");
  Serial.println(path);

  httpClient.beginRequest();
  httpClient.put(path);
  httpClient.sendHeader("Content-Type", "application/json");
  httpClient.sendHeader("Content-Length", jsonData.length());
  httpClient.beginBody();
  httpClient.print(jsonData);
  httpClient.endRequest();

  int statusCode = httpClient.responseStatusCode();
  String response = httpClient.responseBody();

  Serial.print("Status code: ");
  Serial.println(statusCode);
  Serial.print("Response: ");
  Serial.println(response);
}

void readGateStatus() {
  String path = "/devices/gate.json";

  httpClient.get(path);

  int statusCode = httpClient.responseStatusCode();
  String response = httpClient.responseBody();

  Serial.print("Gate status code: ");
  Serial.println(statusCode);
  Serial.print("Gate response: ");
  Serial.println(response);

  if (statusCode == 200) {
    response.trim();
    if (response == "\"open\"" && lastGateState != "open") {
      Serial.println("==> Sending to Mega: garage:open");
      Serial1.println("garage:open");  // Send to Mega
      lastGateState = "open";
    } else if (response == "\"closed\"" && lastGateState != "closed") {
      Serial.println("==> Sending to Mega: garage:close");
      Serial1.println("garage:close");  // Send to Mega
      lastGateState = "closed";
    }
  }
}

void readLightStatus() {
  String path = "/devices/lights/lock.json";

  httpClient.get(path);

  int statusCode = httpClient.responseStatusCode();
  String response = httpClient.responseBody();

  Serial.print("Light status code: ");
  Serial.println(statusCode);
  Serial.print("Light response: ");
  Serial.println(response);

  if (statusCode == 200) {
    response.trim();
    if (response == "true" && !lastLightState) {
      Serial.println("==> Sending to Mega: light:on ALL");
      Serial1.println("light:on ALL");  // Send to Mega
      lastLightState = true;
    } else if (response == "false" && lastLightState) {
      Serial.println("==> Sending to Mega: light:off ALL");
      Serial1.println("light:off ALL");  // Send to Mega
      lastLightState = false;
    }
  }
}

void setup() {
  Serial.begin(115200);
  Serial1.begin(9600);  // Connect to Mega via Serial1
  while (!Serial);

  pinMode(ledPin, OUTPUT);
  digitalWrite(ledPin, LOW);

  connectToWiFi();

  Serial.println("\nReady! Type manual command:");
  Serial.println("gate open  | gate close");
  Serial.println("light on   | light off");
}

void loop() {
  if (WiFi.status() != WL_CONNECTED || WiFi.localIP() == INADDR_NONE) {
    Serial.println("WiFi lost! Reconnecting...");
    digitalWrite(ledPin, LOW);
    connectToWiFi();
  }

  // Manual Serial command (for testing)
  if (Serial.available()) {
    String command = Serial.readStringUntil('\n');
    command.trim();
    Serial.print("Manual command: ");
    Serial.println(command);

    if (command == "gate open") {
      sendToFirebase("/devices/gate.json", "\"open\"");
    } else if (command == "gate close") {
      sendToFirebase("/devices/gate.json", "\"closed\"");
    } else if (command == "light on") {
      sendToFirebase("/devices/lights/lock.json", "true");
    } else if (command == "light off") {
      sendToFirebase("/devices/lights/lock.json", "false");
    } else {
      Serial.println("Unknown command!");
    }
  }

  // Auto listen from Firebase → send to Mega
  static unsigned long lastCheck = 0;
  if (millis() - lastCheck > 3000) {
    lastCheck = millis();

    readGateStatus();
    readLightStatus();
  }
}
