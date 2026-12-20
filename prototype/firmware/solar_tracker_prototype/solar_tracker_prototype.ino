// Dual-axis solar tracker - prototype firmware (Arduino Uno).
// Tracks the sun with four photoresistors and logs panel voltage,
// panel temperature and average photoresistor voltage to a microSD card.

#include <Stepper.h>
#include <OneWire.h>
#include <DallasTemperature.h>
#include <SPI.h>
#include <SD.h>

#define SERIAL_BAUD_RATE 9600
#define STARTUP_DELAY_MS 3000
#define SD_CS_PIN 4
#define LOG_FILE_NAME "data.txt"

#define ONE_WIRE_BUS_PIN 7
#define DS18B20_INDEX 0

#define STEPS_PER_REVOLUTION 500
#define STEPPER_MOTOR_SPEED 10
#define STEPPER_MOTOR_STEPS_PER_MOVE 10

#define DC_MOTOR_PWM_PIN 10
#define DC_MOTOR_DIR_PIN1 9
#define DC_MOTOR_DIR_PIN2 8
#define BOTTOM_LIMIT_SWITCH_PIN A1

#define PHOTORESISTOR_TOP_LEFT A3
#define PHOTORESISTOR_TOP_RIGHT A5
#define PHOTORESISTOR_BOT_LEFT A2
#define PHOTORESISTOR_BOT_RIGHT A4
#define VOLTAGE_DIVIDER_PIN A0

#define ADC_TO_VOLTS (5.0 / 1023.0)
// The panel voltage is measured across one 1 MOhm resistor of a 3 x 1 MOhm divider.
#define VOLTAGE_DIVIDER_RATIO 3.0
#define TOP_BOT_THRESHOLD_V 0.04
#define LEFT_RIGHT_THRESHOLD_V 0.03

float voltageTop = 0;
float voltageBot = 0;
float voltageLeft = 0;
float voltageRight = 0;
float voltagePhotoAvg = 0;
float voltageTopBotDiff = 0;
float voltageLeftRightDiff = 0;
float voltageDivider = 0;
float voltagePanel = 0;
float temperature = 0;
unsigned long sampleNumber = 1;

Stepper stepperMotor(STEPS_PER_REVOLUTION, 2, 3, 5, 6);
OneWire oneWire(ONE_WIRE_BUS_PIN);
DallasTemperature temperatureSensor(&oneWire);
File dataFile;

float readAverageVoltage(uint8_t firstPin, uint8_t secondPin) {
  return (analogRead(firstPin) + analogRead(secondPin)) / 2.0 * ADC_TO_VOLTS;
}

void setTiltMotor(uint8_t enable, uint8_t direction1, uint8_t direction2) {
  digitalWrite(DC_MOTOR_PWM_PIN, enable);
  digitalWrite(DC_MOTOR_DIR_PIN1, direction1);
  digitalWrite(DC_MOTOR_DIR_PIN2, direction2);
}

void stopTiltMotor() {
  setTiltMotor(LOW, LOW, LOW);
}

void setup() {
  Serial.begin(SERIAL_BAUD_RATE);
  stepperMotor.setSpeed(STEPPER_MOTOR_SPEED);
  temperatureSensor.begin();

  pinMode(DC_MOTOR_PWM_PIN, OUTPUT);
  pinMode(DC_MOTOR_DIR_PIN1, OUTPUT);
  pinMode(DC_MOTOR_DIR_PIN2, OUTPUT);
  stopTiltMotor();
  pinMode(BOTTOM_LIMIT_SWITCH_PIN, INPUT_PULLUP);

  delay(STARTUP_DELAY_MS);

  Serial.println("Initializing microSD card...");
  while (!SD.begin(SD_CS_PIN)) {
    Serial.println("Waiting for microSD card...");
    delay(500);
  }
  Serial.println("microSD card: OK");

  dataFile = SD.open(LOG_FILE_NAME, FILE_WRITE);
  if (dataFile) {
    dataFile.println("Measurement series: -");
    dataFile.println("Date: --.--.----, Start hour: --:--, End hour: --:--");
    dataFile.println("Measurement session description: -");
    dataFile.println("Weather: -");
    dataFile.println("Sample,Time [ms],Divider voltage [V],Panel voltage [V],Temperature [C],Photoresistor average [V]");
    dataFile.close();
  } else {
    Serial.println("Unable to open " LOG_FILE_NAME);
  }
}

void takeMeasurement() {
  voltageTop = readAverageVoltage(PHOTORESISTOR_TOP_LEFT, PHOTORESISTOR_TOP_RIGHT);
  voltageBot = readAverageVoltage(PHOTORESISTOR_BOT_LEFT, PHOTORESISTOR_BOT_RIGHT);
  voltageLeft = readAverageVoltage(PHOTORESISTOR_TOP_LEFT, PHOTORESISTOR_BOT_LEFT);
  voltageRight = readAverageVoltage(PHOTORESISTOR_TOP_RIGHT, PHOTORESISTOR_BOT_RIGHT);

  voltagePhotoAvg = (voltageTop + voltageBot + voltageLeft + voltageRight) / 4.0;
  voltageTopBotDiff = fabs(voltageTop - voltageBot);
  voltageLeftRightDiff = fabs(voltageLeft - voltageRight);

  voltageDivider = analogRead(VOLTAGE_DIVIDER_PIN) * ADC_TO_VOLTS;
  voltagePanel = voltageDivider * VOLTAGE_DIVIDER_RATIO;

  temperatureSensor.requestTemperatures();
  temperature = temperatureSensor.getTempCByIndex(DS18B20_INDEX);
}

void saveData() {
  // Re-initialize the card before every write so logging resumes after a card glitch.
  SD.begin(SD_CS_PIN);
  delay(50);
  dataFile = SD.open(LOG_FILE_NAME, FILE_WRITE);
  delay(50);
  if (dataFile) {
    dataFile.print(sampleNumber);
    dataFile.print(",");
    dataFile.print(millis());
    dataFile.print(",");
    dataFile.print(voltageDivider);
    dataFile.print(",");
    dataFile.print(voltagePanel);
    dataFile.print(",");
    dataFile.print(temperature);
    dataFile.print(",");
    dataFile.println(voltagePhotoAvg);
    dataFile.close();
  } else {
    Serial.println("Unable to open " LOG_FILE_NAME);
  }
}

void printMeasurement() {
  Serial.print("Sample: ");
  Serial.print(sampleNumber);
  Serial.print("\tTime [ms]: ");
  Serial.print(millis());
  Serial.print("\tTop: ");
  Serial.print(voltageTop);
  Serial.print("\tBottom: ");
  Serial.print(voltageBot);
  Serial.print("\tLeft: ");
  Serial.print(voltageLeft);
  Serial.print("\tRight: ");
  Serial.print(voltageRight);
  Serial.print("\tDivider: ");
  Serial.print(voltageDivider);
  Serial.print("\tPanel: ");
  Serial.print(voltagePanel);
  Serial.print("\tTemperature: ");
  Serial.println(temperature);
}

void moveTracker() {
  if (voltageTopBotDiff > TOP_BOT_THRESHOLD_V) {
    if (voltageTop > voltageBot) {
      // Tilt down unless the screw mechanism has reached its lower end position.
      if (digitalRead(BOTTOM_LIMIT_SWITCH_PIN) == HIGH) {
        setTiltMotor(HIGH, LOW, HIGH);
      } else {
        stopTiltMotor();
      }
    } else {
      setTiltMotor(HIGH, HIGH, LOW);
    }
  } else {
    stopTiltMotor();
  }

  if (voltageLeftRightDiff > LEFT_RIGHT_THRESHOLD_V) {
    if (voltageLeft < voltageRight) {
      stepperMotor.step(-STEPPER_MOTOR_STEPS_PER_MOVE);
    } else {
      stepperMotor.step(STEPPER_MOTOR_STEPS_PER_MOVE);
    }
  }
}

void loop() {
  takeMeasurement();
  saveData();
  printMeasurement();
  sampleNumber++;
  moveTracker();
}
