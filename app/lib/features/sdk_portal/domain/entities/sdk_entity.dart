import 'package:flutter/material.dart';

import '../../../api_gateway/domain/entities/api_gateway_entity.dart';

enum SdkLanguage {
  dart('Dart', 'dart', Icons.flutter_dash),
  python('Python', 'py', Icons.code),
  javascript('JavaScript', 'js', Icons.javascript),
  typescript('TypeScript', 'ts', Icons.code),
  go('Go', 'go', Icons.terminal),
  rust('Rust', 'rs', Icons.memory),
  csharp('C#', 'cs', Icons.window),
  java('Java', 'java', Icons.coffee);

  final String displayName;
  final String fileExtension;
  final IconData icon;

  const SdkLanguage(this.displayName, this.fileExtension, this.icon);

  static SdkLanguage fromString(String value) {
    return SdkLanguage.values.firstWhere(
      (l) => l.name == value,
      orElse: () => SdkLanguage.dart,
    );
  }

  String get installCommand => switch (this) {
        dart => 'dart pub add nexloza_sdk',
        python => 'pip install nexloza-sdk',
        javascript || typescript => 'npm install nexloza-sdk',
        go => 'go get github.com/nexloza/sdk-go',
        rust => 'cargo add nexloza-sdk',
        csharp => 'dotnet add package NexLoza.Sdk',
        java => 'implementation "com.nexloza:sdk:1.0.0"',
      };

  String get quickStartSnippet => switch (this) {
        dart => '''
import 'package:nexloza_sdk/nexloza_sdk.dart';

final client = NexLozaClient(apiKey: 'YOUR_KEY');
final devices = await client.devices.list();
print('Found \${devices.length} devices');''',
        python => '''
from nexloza import NexLozaClient

client = NexLozaClient(api_key="YOUR_KEY")
devices = client.devices.list()
print(f"Found {len(devices)} devices")''',
        javascript || typescript => '''
import { NexLozaClient } from 'nexloza-sdk';

const client = new NexLozaClient({ apiKey: 'YOUR_KEY' });
const devices = await client.devices.list();
console.log(`Found \${devices.length} devices`);''',
        go => '''
import "github.com/nexloza/sdk-go"

client := nexloza.NewClient("YOUR_KEY")
devices, _ := client.Devices.List()
fmt.Printf("Found %d devices\\n", len(devices))''',
        rust => '''
use nexloza_sdk::NexLozaClient;

let client = NexLozaClient::new("YOUR_KEY");
let devices = client.devices().list().await?;
println!("Found {} devices", devices.len());''',
        csharp => '''
using NexLoza.Sdk;

var client = new NexLozaClient("YOUR_KEY");
var devices = await client.Devices.ListAsync();
Console.WriteLine(\$"Found {devices.Count} devices");''',
        java => '''
import com.nexloza.sdk.NexLozaClient;

var client = new NexLozaClient("YOUR_KEY");
var devices = client.devices().list();
System.out.printf("Found %d devices%n", devices.size());''',
      };
}

class SdkExample {
  final SdkLanguage language;
  final String title;
  final String description;
  final String code;
  final String? endpoint;

  const SdkExample({
    required this.language,
    required this.title,
    required this.description,
    required this.code,
    this.endpoint,
  });

  factory SdkExample.fromJson(Map<String, dynamic> json) {
    return SdkExample(
      language: SdkLanguage.fromString(json['language'] as String),
      title: json['title'] as String,
      description: json['description'] as String? ?? '',
      code: json['code'] as String,
      endpoint: json['endpoint'] as String?,
    );
  }
}

class ApiDocSection {
  final String title;
  final String description;
  final List<ApiEndpoint> endpoints;
  final List<SdkExample> examples;

  const ApiDocSection({
    required this.title,
    required this.description,
    this.endpoints = const [],
    this.examples = const [],
  });
}
