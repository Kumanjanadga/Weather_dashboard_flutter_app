import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Weather Dashboard',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const WeatherDashboard(),
    );
  }
}

class WeatherDashboard extends StatefulWidget {
  const WeatherDashboard({super.key});

  @override
  State<WeatherDashboard> createState() => _WeatherDashboardState();
}

class _WeatherDashboardState extends State<WeatherDashboard> {
  final TextEditingController _indexController = TextEditingController(text: '224114G');
  
  double? _latitude;
  double? _longitude;
  String? _requestUrl;
  String? _temperature;
  String? _windSpeed;
  String? _weatherCode;
  String? _lastUpdate;
  bool _isLoading = false;
  String? _errorMessage;
  bool _isCached = false;

  @override
  void initState() {
    super.initState();
    _loadCachedData();
  }

  @override
  void dispose() {
    _indexController.dispose();
    super.dispose();
  }

  void _computeCoordinates(String index) {
    String numericPart = index.replaceAll(RegExp(r'[^0-9]'), '');
    
    if (numericPart.length >= 4) {
      int firstTwo = int.parse(numericPart.substring(0, 2));
      int nextTwo = int.parse(numericPart.substring(2, 4));
      
      setState(() {
        _latitude = 5.0 + (firstTwo / 10.0);
        _longitude = 79.0 + (nextTwo / 10.0);
        _requestUrl = 'https://api.open-meteo.com/v1/forecast?latitude=${_latitude!.toStringAsFixed(1)}&longitude=${_longitude!.toStringAsFixed(1)}&current_weather=true';
      });
    }
  }

  Future<void> _fetchWeather() async {
    String index = _indexController.text.trim();
    
    if (index.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter your student index';
      });
      return;
    }

    _computeCoordinates(index);
    
    if (_latitude == null || _longitude == null) {
      setState(() {
        _errorMessage = 'Invalid index format';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _isCached = false;
    });

    try {
      final response = await http.get(
        Uri.parse(_requestUrl!),
        headers: {'Accept': 'application/json'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final currentWeather = data['current_weather'];
        
        String updateTime = DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now());
        
        setState(() {
          _temperature = currentWeather['temperature'].toString();
          _windSpeed = currentWeather['windspeed'].toString();
          _weatherCode = currentWeather['weathercode'].toString();
          _lastUpdate = updateTime;
          _isLoading = false;
          _isCached = false;
        });

        await _cacheWeatherData(index);
      } else {
        throw Exception('Failed to load weather data');
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Network error: ${e.toString().contains('SocketException') ? 'No internet connection' : 'Failed to fetch data'}';
      });
      
      await _loadCachedData();
      if (_temperature != null) {
        setState(() {
          _isCached = true;
          _errorMessage = '$_errorMessage\nShowing cached data';
        });
      }
    }
  }

  Future<void> _cacheWeatherData(String index) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('cached_index', index);
    await prefs.setString('cached_latitude', _latitude.toString());
    await prefs.setString('cached_longitude', _longitude.toString());
    await prefs.setString('cached_temperature', _temperature ?? '');
    await prefs.setString('cached_windspeed', _windSpeed ?? '');
    await prefs.setString('cached_weathercode', _weatherCode ?? '');
    await prefs.setString('cached_lastupdate', _lastUpdate ?? '');
    await prefs.setString('cached_url', _requestUrl ?? '');
  }

  Future<void> _loadCachedData() async {
    final prefs = await SharedPreferences.getInstance();
    String? cachedIndex = prefs.getString('cached_index');
    
    if (cachedIndex != null) {
      setState(() {
        _indexController.text = cachedIndex;
        _latitude = double.tryParse(prefs.getString('cached_latitude') ?? '');
        _longitude = double.tryParse(prefs.getString('cached_longitude') ?? '');
        _temperature = prefs.getString('cached_temperature');
        _windSpeed = prefs.getString('cached_windspeed');
        _weatherCode = prefs.getString('cached_weathercode');
        _lastUpdate = prefs.getString('cached_lastupdate');
        _requestUrl = prefs.getString('cached_url');
        _isCached = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('Weather Dashboard'),
        elevation: 2,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              elevation: 3,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Student Index',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _indexController,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        hintText: 'e.g., 224114G',
                        prefixIcon: Icon(Icons.school),
                      ),
                      keyboardType: TextInputType.text,
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16),

            if (_latitude != null && _longitude != null)
              Card(
                elevation: 3,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Computed Coordinates',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.location_on, size: 20, color: Colors.red),
                          const SizedBox(width: 8),
                          Text(
                            'Latitude: ${_latitude!.toStringAsFixed(2)}°',
                            style: const TextStyle(fontSize: 15),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.location_on, size: 20, color: Colors.blue),
                          const SizedBox(width: 8),
                          Text(
                            'Longitude: ${_longitude!.toStringAsFixed(2)}°',
                            style: const TextStyle(fontSize: 15),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 16),

            ElevatedButton.icon(
              onPressed: _isLoading ? null : _fetchWeather,
              icon: _isLoading 
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.cloud_download),
              label: Text(_isLoading ? 'Fetching...' : 'Fetch Weather'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),

            const SizedBox(height: 16),

            if (_errorMessage != null)
              Card(
                color: Colors.red.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: Colors.red),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            if (_temperature != null)
              Card(
                elevation: 4,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Current Weather',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (_isCached)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.orange.shade100,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text(
                                '(cached)',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.orange,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const Divider(height: 24),
                      _buildWeatherRow(Icons.thermostat, 'Temperature', '$_temperature°C'),
                      const SizedBox(height: 12),
                      _buildWeatherRow(Icons.air, 'Wind Speed', '$_windSpeed km/h'),
                      const SizedBox(height: 12),
                      _buildWeatherRow(Icons.wb_sunny, 'Weather Code', _weatherCode!),
                      const SizedBox(height: 12),
                      _buildWeatherRow(Icons.access_time, 'Last Updated', _lastUpdate!),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 16),

            if (_requestUrl != null)
              Card(
                color: Colors.grey.shade100,
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Request URL:',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      SelectableText(
                        _requestUrl!,
                        style: const TextStyle(
                          fontSize: 10,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeatherRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 24, color: Colors.blue),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}