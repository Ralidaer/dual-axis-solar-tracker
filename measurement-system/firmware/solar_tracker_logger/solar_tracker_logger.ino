// Dual-axis solar tracker - measurement system firmware (Arduino Uno).
// Tracks the sun with four photoresistors and logs PV cell voltage, current,
// power, average photoresistor voltage and temperature to a microSD card.

#include <Stepper.h>
#include <OneWire.h>
#include <DallasTemperature.h>
#include <SPI.h>
#include <Wire.h>
#include <INA226.h>
#include <SdFat.h>

// Uncomment to enable serial debug output. The stepper motor uses pin D0 (RX),
// so serial mode is intended for bench testing only.
//#define SERIAL_EN
#ifdef SERIAL_EN
  #define SERIAL_BEGIN(x) Serial.begin(x)
  #define SERIAL_PRINT(x) Serial.print(x)
  #define SERIAL_PRINTLN(x) Serial.println(x)
#else
  #define SERIAL_BEGIN(x)
  #define SERIAL_PRINT(x)
  #define SERIAL_PRINTLN(x)
#endif

#define SERIAL_BAUD_RATE 115200
#define STARTUP_STEP_DELAY_MS 200
#define LOOP_DELAY_MS 500
#define RETRY_DELAY_MS 1000

#define ONE_WIRE_BUS_PIN 7
#define DS18B20_INDEX 0

#define STEPS_PER_REVOLUTION 500
#define STEPPER_MOTOR_SPEED 10
#define STEPPER_MOTOR_STEPS_PER_MOVE 20

#define DC_MOTOR_PWM_PIN 10
#define DC_MOTOR_DIR_PIN1 9
#define DC_MOTOR_DIR_PIN2 8
#define BOTTOM_LIMIT_SWITCH_PIN 2

#define PHOTORESISTOR_TOP_LEFT A3
#define PHOTORESISTOR_TOP_RIGHT A0
#define PHOTORESISTOR_BOT_LEFT A2
#define PHOTORESISTOR_BOT_RIGHT A1

#define ADC_TO_VOLTS (5.0 / 1023.0)
#define TOP_BOT_THRESHOLD_V 0.04
#define LEFT_RIGHT_THRESHOLD_V 0.03

#define INA226_I2C_ADDRESS 0x40
#define INA226_MAX_CURRENT_A 0.500
#define INA226_SHUNT_OHMS 0.1

#define SD_CS_PIN 4
#define LOG_FILE_NAME "data.txt"

float voltageTop = 0;
float voltageBot = 0;
float voltageLeft = 0;
float voltageRight = 0;
float voltagePhotoAvg = 0;
float voltageTopBotDiff = 0;
float voltageLeftRightDiff = 0;
float voltagePvCell = 0;
float currentPvCell = 0;
float temperature = 0;

INA226 ina(INA226_I2C_ADDRESS);
Stepper stepperMotor(STEPS_PER_REVOLUTION, 0, 3, 5, 6);
OneWire oneWire(ONE_WIRE_BUS_PIN);
DallasTemperature temperatureSensor(&oneWire);
SdFat sd;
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

bool isTiltMotorMovingDown() {
  return digitalRead(DC_MOTOR_DIR_PIN1) == LOW && digitalRead(DC_MOTOR_DIR_PIN2) == HIGH;
}

void onBottomLimitReached() {
  if (isTiltMotorMovingDown()) {
    stopTiltMotor();
  }
}

void waitForSdCard() {
  while (!sd.begin(SD_CS_PIN)) {
    SERIAL_PRINTLN("microSD card could not connect. Fix the issue!");
    delay(RETRY_DELAY_MS);
  }
}

void setupIna226() {
  ina.setShuntVoltageConversionTime();
  ina.setBusVoltageConversionTime();
  ina.setAverage();
  ina.setMaxCurrentShunt(INA226_MAX_CURRENT_A, INA226_SHUNT_OHMS);
  while (!ina.begin()) {
    SERIAL_PRINTLN("INA226 could not connect. Fix the issue!");
    delay(RETRY_DELAY_MS);
  }
}

void writeLogHeader() {
  dataFile = sd.open(LOG_FILE_NAME, FILE_WRITE);
  if (dataFile) {
    dataFile.println("Measurement series:0");
    dataFile.println("Date:--.--.----");
    dataFile.println("Start hour:--:--");
    dataFile.println("End hour:--:--");
    dataFile.println("Measurement session description:---");
    dataFile.println("Weather:---");
    dataFile.println("Voltage_PVCell [V];Current_PVCell [mA];Power_PVCell [mW];Voltage_PhotoAvg [V];Temperature [C]");
    dataFile.close();
    SERIAL_PRINTLN("Log header saved to microSD card: OK");
  } else {
    SERIAL_PRINTLN("Unable to open " LOG_FILE_NAME);
  }
}

void setup() {
  Wire.begin();
  SERIAL_BEGIN(SERIAL_BAUD_RATE);
  SERIAL_PRINTLN("Solar tracker starting");
  delay(STARTUP_STEP_DELAY_MS);

  temperatureSensor.begin();
  SERIAL_PRINTLN("DS18B20: OK");
  delay(STARTUP_STEP_DELAY_MS);

  setupIna226();
  SERIAL_PRINTLN("INA226: OK");
  delay(STARTUP_STEP_DELAY_MS);

  stepperMotor.setSpeed(STEPPER_MOTOR_SPEED);
  SERIAL_PRINTLN("Stepper motor: OK");
  delay(STARTUP_STEP_DELAY_MS);

  pinMode(DC_MOTOR_PWM_PIN, OUTPUT);
  pinMode(DC_MOTOR_DIR_PIN1, OUTPUT);
  pinMode(DC_MOTOR_DIR_PIN2, OUTPUT);
  stopTiltMotor();
  SERIAL_PRINTLN("DC motor: OK");
  delay(STARTUP_STEP_DELAY_MS);

#ifdef SERIAL_EN
  SERIAL_PRINTLN("Bottom limit switch: disabled in serial debug mode");
#else
  pinMode(BOTTOM_LIMIT_SWITCH_PIN, INPUT);
  attachInterrupt(digitalPinToInterrupt(BOTTOM_LIMIT_SWITCH_PIN), onBottomLimitReached, FALLING);
#endif
  delay(STARTUP_STEP_DELAY_MS);

  waitForSdCard();
  SERIAL_PRINTLN("microSD card: OK");
  delay(STARTUP_STEP_DELAY_MS);

  writeLogHeader();
  delay(STARTUP_STEP_DELAY_MS);
}

void takeMeasurement() {
  voltageTop = readAverageVoltage(PHOTORESISTOR_TOP_LEFT, PHOTORESISTOR_TOP_RIGHT);
  voltageBot = readAverageVoltage(PHOTORESISTOR_BOT_LEFT, PHOTORESISTOR_BOT_RIGHT);
  voltageLeft = readAverageVoltage(PHOTORESISTOR_TOP_LEFT, PHOTORESISTOR_BOT_LEFT);
  voltageRight = readAverageVoltage(PHOTORESISTOR_TOP_RIGHT, PHOTORESISTOR_BOT_RIGHT);

  voltagePhotoAvg = (voltageTop + voltageBot + voltageLeft + voltageRight) / 4.0;
  voltageTopBotDiff = fabs(voltageTop - voltageBot);
  voltageLeftRightDiff = fabs(voltageLeft - voltageRight);

  voltagePvCell = ina.getBusVoltage();
  currentPvCell = ina.getCurrent_mA();

  temperatureSensor.requestTemperatures();
  temperature = temperatureSensor.getTempCByIndex(DS18B20_INDEX);
}

void saveData() {
  // Re-initialize the card before every write so logging resumes after a card glitch.
  waitForSdCard();

  dataFile = sd.open(LOG_FILE_NAME, FILE_WRITE);
  if (dataFile) {
    dataFile.print(voltagePvCell);
    dataFile.print(";");
    dataFile.print(currentPvCell);
    dataFile.print(";");
    dataFile.print(voltagePvCell * currentPvCell);
    dataFile.print(";");
    dataFile.print(voltagePhotoAvg);
    dataFile.print(";");
    dataFile.println(temperature);
    dataFile.close();
    SERIAL_PRINT("Voltage [V]: ");
    SERIAL_PRINTLN(voltagePvCell);
    SERIAL_PRINT("Current [mA]: ");
    SERIAL_PRINTLN(currentPvCell);
  } else {
    SERIAL_PRINTLN("Unable to open " LOG_FILE_NAME);
  }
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
  moveTracker();
  delay(LOOP_DELAY_MS);
}
