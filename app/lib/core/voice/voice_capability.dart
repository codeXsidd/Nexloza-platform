import '../../features/devices/domain/entities/actuator_entity.dart';
import '../../features/devices/domain/entities/device_entity.dart';
import '../../features/devices/domain/entities/sensor_entity.dart';

enum VoiceCapabilityType {
  power,
  brightness,
  fanSpeed,
  color,
  temperatureReading,
  humidityReading,
  lock,
  valve,
  thermostatMode,
  sensorQuery,
  reachability;

  String get displayName => switch (this) {
    power => 'Power',
    brightness => 'Brightness',
    fanSpeed => 'Fan Speed',
    color => 'Color',
    temperatureReading => 'Temperature',
    humidityReading => 'Humidity',
    lock => 'Lock',
    valve => 'Valve',
    thermostatMode => 'Thermostat',
    sensorQuery => 'Sensor',
    reachability => 'Reachability',
  };
}

class VoiceCapability {
  final String id;
  final String deviceId;
  final String deviceName;
  final VoiceCapabilityType capabilityType;
  final bool isReadable;
  final bool isWritable;
  final double? minValue;
  final double? maxValue;
  final double? step;
  final String? unit;
  final dynamic currentValue;
  final List<String>? supportedModes;
  final String? alexaInterface;
  final String? googleTrait;
  final String? commandKey;
  final String? telemetryKey;

  const VoiceCapability({
    required this.id,
    required this.deviceId,
    required this.deviceName,
    required this.capabilityType,
    required this.isReadable,
    required this.isWritable,
    this.minValue,
    this.maxValue,
    this.step,
    this.unit,
    this.currentValue,
    this.supportedModes,
    this.alexaInterface,
    this.googleTrait,
    this.commandKey,
    this.telemetryKey,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'device_id': deviceId,
    'device_name': deviceName,
    'capability_type': capabilityType.name,
    'is_readable': isReadable,
    'is_writable': isWritable,
    if (minValue != null) 'min_value': minValue,
    if (maxValue != null) 'max_value': maxValue,
    if (step != null) 'step': step,
    if (unit != null) 'unit': unit,
    if (currentValue != null) 'current_value': currentValue,
    if (supportedModes != null) 'supported_modes': supportedModes,
    if (alexaInterface != null) 'alexa_interface': alexaInterface,
    if (googleTrait != null) 'google_trait': googleTrait,
  };
}

class VoiceCapabilityMapper {
  const VoiceCapabilityMapper._();

  static List<VoiceCapability> mapActuator(
    ActuatorDefinition actuator,
    Device device,
  ) {
    final caps = <VoiceCapability>[];
    final prefix = '${device.id}:${actuator.id}';

    switch (actuator.actuatorType) {
      case ActuatorType.light:
        caps.add(_powerCap(prefix, actuator, device));
        if (actuator.controlType == ControlType.slider) {
          caps.add(
            VoiceCapability(
              id: '$prefix:brightness',
              deviceId: device.id,
              deviceName: device.name,
              capabilityType: VoiceCapabilityType.brightness,
              isReadable: true,
              isWritable: true,
              minValue: actuator.minValue,
              maxValue: actuator.maxValue,
              step: actuator.step,
              unit: '%',
              currentValue: actuator.currentValue,
              commandKey: actuator.commandKey,
              alexaInterface: 'Alexa.BrightnessController',
              googleTrait: 'action.devices.traits.Brightness',
            ),
          );
        }

      case ActuatorType.rgbLed:
        caps.add(_powerCap(prefix, actuator, device));
        caps.add(
          VoiceCapability(
            id: '$prefix:color',
            deviceId: device.id,
            deviceName: device.name,
            capabilityType: VoiceCapabilityType.color,
            isReadable: true,
            isWritable: true,
            currentValue: actuator.currentState['color'],
            commandKey: actuator.commandKey,
            alexaInterface: 'Alexa.ColorController',
            googleTrait: 'action.devices.traits.ColorSetting',
          ),
        );

      case ActuatorType.fan:
        caps.add(_powerCap(prefix, actuator, device));
        if (actuator.controlType == ControlType.slider ||
            actuator.controlType == ControlType.numeric) {
          caps.add(
            VoiceCapability(
              id: '$prefix:fanSpeed',
              deviceId: device.id,
              deviceName: device.name,
              capabilityType: VoiceCapabilityType.fanSpeed,
              isReadable: true,
              isWritable: true,
              minValue: actuator.minValue,
              maxValue: actuator.maxValue,
              step: actuator.step,
              unit: '%',
              currentValue: actuator.currentValue,
              commandKey: actuator.commandKey,
              alexaInterface: 'Alexa.PercentageController',
              googleTrait: 'action.devices.traits.FanSpeed',
            ),
          );
        }

      case ActuatorType.heater || ActuatorType.cooler:
        caps.add(_powerCap(prefix, actuator, device));
        caps.add(
          VoiceCapability(
            id: '$prefix:thermostat',
            deviceId: device.id,
            deviceName: device.name,
            capabilityType: VoiceCapabilityType.thermostatMode,
            isReadable: true,
            isWritable: true,
            minValue: actuator.minValue,
            maxValue: actuator.maxValue,
            step: actuator.step,
            unit: '°C',
            currentValue: actuator.currentValue,
            supportedModes: const ['heat', 'cool', 'off'],
            commandKey: actuator.commandKey,
            alexaInterface: 'Alexa.ThermostatController',
            googleTrait: 'action.devices.traits.TemperatureSetting',
          ),
        );

      case ActuatorType.lock:
        caps.add(
          VoiceCapability(
            id: '$prefix:lock',
            deviceId: device.id,
            deviceName: device.name,
            capabilityType: VoiceCapabilityType.lock,
            isReadable: true,
            isWritable: true,
            currentValue: actuator.isOn,
            commandKey: actuator.commandKey,
            alexaInterface: 'Alexa.LockController',
            googleTrait: 'action.devices.traits.LockUnlock',
          ),
        );

      case ActuatorType.valve:
        caps.add(
          VoiceCapability(
            id: '$prefix:valve',
            deviceId: device.id,
            deviceName: device.name,
            capabilityType: VoiceCapabilityType.valve,
            isReadable: true,
            isWritable: true,
            currentValue: actuator.isOn,
            commandKey: actuator.commandKey,
            alexaInterface: 'Alexa.PowerController',
            googleTrait: 'action.devices.traits.OpenClose',
          ),
        );

      case ActuatorType.relay ||
          ActuatorType.switchType ||
          ActuatorType.smartPlug:
        caps.add(_powerCap(prefix, actuator, device));

      case ActuatorType.pump ||
          ActuatorType.motor ||
          ActuatorType.servo ||
          ActuatorType.buzzer ||
          ActuatorType.display ||
          ActuatorType.custom:
        caps.add(_powerCap(prefix, actuator, device));
    }

    return caps;
  }

  static List<VoiceCapability> mapSensor(
    SensorDefinition sensor,
    Device device,
  ) {
    final prefix = '${device.id}:${sensor.id}';

    return switch (sensor.sensorType) {
      SensorType.temperature => [
        VoiceCapability(
          id: '$prefix:temperature',
          deviceId: device.id,
          deviceName: device.name,
          capabilityType: VoiceCapabilityType.temperatureReading,
          isReadable: true,
          isWritable: false,
          minValue: sensor.minValue,
          maxValue: sensor.maxValue,
          unit: sensor.unit ?? '°C',
          telemetryKey: sensor.telemetryKey,
          alexaInterface: 'Alexa.TemperatureSensor',
          googleTrait: 'action.devices.traits.TemperatureControl',
        ),
      ],
      SensorType.humidity => [
        VoiceCapability(
          id: '$prefix:humidity',
          deviceId: device.id,
          deviceName: device.name,
          capabilityType: VoiceCapabilityType.humidityReading,
          isReadable: true,
          isWritable: false,
          minValue: sensor.minValue,
          maxValue: sensor.maxValue,
          unit: sensor.unit ?? '%',
          telemetryKey: sensor.telemetryKey,
          alexaInterface: 'Alexa.TemperatureSensor',
          googleTrait: 'action.devices.traits.HumiditySetting',
        ),
      ],
      _ => [
        VoiceCapability(
          id: '$prefix:sensor',
          deviceId: device.id,
          deviceName: device.name,
          capabilityType: VoiceCapabilityType.sensorQuery,
          isReadable: true,
          isWritable: false,
          minValue: sensor.minValue,
          maxValue: sensor.maxValue,
          unit: sensor.unit,
          telemetryKey: sensor.telemetryKey,
        ),
      ],
    };
  }

  static VoiceCapability _powerCap(
    String prefix,
    ActuatorDefinition actuator,
    Device device,
  ) {
    return VoiceCapability(
      id: '$prefix:power',
      deviceId: device.id,
      deviceName: device.name,
      capabilityType: VoiceCapabilityType.power,
      isReadable: true,
      isWritable: true,
      currentValue: actuator.isOn,
      commandKey: actuator.commandKey,
      alexaInterface: 'Alexa.PowerController',
      googleTrait: 'action.devices.traits.OnOff',
    );
  }
}
