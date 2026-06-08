import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:weather/weather.dart';
import 'package:weather_app/consts.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final WeatherFactory wf = WeatherFactory(OPENWEATHER_API_KEY);
  Weather? _weather;

  bool _isDarkMode = false;
  String _selectedCity = "Coimbatore";
  Timer? _timer;
  DateTime _currentLocationTime = DateTime.now();

  // --- NEW OVERRIDE STATE FLAG ---
  bool _isManualThemeOverride = false;

  final Map<String, double> _cityOffsets = {
    "Coimbatore": 5.5, "Mumbai": 5.5, "Delhi": 5.5, "Bengaluru": 5.5, "Kolkata": 5.5,
    "New York": -4.0, "Los Angeles": -7.0, "Chicago": -5.0, "Miami": -4.0, "Toronto": -4.0, "Vancouver": -7.0,
    "London": 1.0, "Paris": 2.0, "Berlin": 2.0, "Rome": 2.0, "Madrid": 2.0, "Amsterdam": 2.0, "Moscow": 3.0,
    "São Paulo": -3.0, "Buenos Aires": -3.0, "Bogota": -5.0, "Lima": -5.0, "Santiago": -4.0,
    "Cairo": 3.0, "Johannesburg": 2.0, "Nairobi": 3.0, "Lagos": 1.0, "Casablanca": 1.0,
    "Tokyo": 9.0, "Singapore": 8.0, "Dubai": 4.0, "Bangkok": 7.0, "Seoul": 9.0, "Hong Kong": 8.0,
    "Sydney": 10.0, "Melbourne": 10.0, "Brisbane": 10.0, "Auckland": 12.0
  };

  late List<String> _cities;

  @override
  void initState() {
    super.initState();
    _cities = _cityOffsets.keys.toList()..sort();
    _fetchWeatherData(_selectedCity);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _updateLocalTime();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _updateLocalTime() {
    double offset = _cityOffsets[_selectedCity] ?? 5.5;
    DateTime utcTime = DateTime.now().toUtc();
    setState(() {
      _currentLocationTime = utcTime.add(Duration(minutes: (offset * 60).round()));

      // Only auto-update if the user hasn't explicitly clicked the manual toggle button
      if (!_isManualThemeOverride) {
        _updateThemeBasedOnSun();
      }
    });
  }

  void _updateThemeBasedOnSun() {
    if (_weather == null || _weather!.sunrise == null || _weather!.sunset == null) return;

    final sunriseUtc = _weather!.sunrise!.toUtc();
    final sunsetUtc = _weather!.sunset!.toUtc();
    final currentUtc = DateTime.now().toUtc();

    bool shouldBeDark = currentUtc.isBefore(sunriseUtc) || currentUtc.isAfter(sunsetUtc);

    if (_isDarkMode != shouldBeDark) {
      setState(() {
        _isDarkMode = shouldBeDark;
      });
    }
  }

  void _fetchWeatherData(String cityName) {
    wf.currentWeatherByCityName(cityName).then((w) {
      setState(() {
        _weather = w;
        _updateLocalTime();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = _isDarkMode ? const Color(0xFF0F0F14) : const Color(0xFFF8F9FA);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: IconButton(
              icon: Icon(
                _isDarkMode ? Icons.wb_sunny_rounded : Icons.nightlight_round,
                color: _isDarkMode ? Colors.amber[400] : Colors.blueGrey[800],
              ),
              // --- UPDATED MANUAL TOGGLE ACTION ---
              onPressed: () {
                setState(() {
                  _isManualThemeOverride = true; // Block auto-theme changes until the city switches
                  _isDarkMode = !_isDarkMode; // Directly flip user selection
                });
              },
            ),
          )
        ],
      ),
      body: _buildUI(),
    );
  }

  Widget _buildUI() {
    if (_weather == null) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.indigoAccent),
      );
    }
    return SafeArea(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Container(
          width: MediaQuery.sizeOf(context).width,
          padding: const EdgeInsets.symmetric(vertical: 24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _locationHeader(),
              SizedBox(
                height: MediaQuery.sizeOf(context).height * 0.06,
              ),
              _dateTimeInfo(),
              SizedBox(
                height: MediaQuery.sizeOf(context).height * 0.04,
              ),
              _weatherIcon(),
              SizedBox(
                height: MediaQuery.sizeOf(context).height * 0.02,
              ),
              _currentTemp(),
              SizedBox(
                height: MediaQuery.sizeOf(context).height * 0.03,
              ),
              _extraInfo(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _locationHeader() {
    final textColor = _isDarkMode ? Colors.white : const Color(0xFF1E1E24);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      decoration: BoxDecoration(
        color: _isDarkMode ? Colors.white.withOpacity(0.06) : Colors.black.withOpacity(0.04),
        borderRadius: BorderRadius.circular(24),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _cities.contains(_selectedCity) ? _selectedCity : _cities.first,
          dropdownColor: _isDarkMode ? const Color(0xFF181820) : Colors.white,
          icon: Icon(Icons.keyboard_arrow_down_rounded, color: textColor),
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: textColor,
            letterSpacing: 0.3,
          ),
          items: _cities.map((String city) {
            return DropdownMenuItem<String>(
              value: city,
              child: Text(city),
            );
          }).toList(),
          onChanged: (String? newValue) {
            if (newValue != null && newValue != _selectedCity) {
              setState(() {
                _selectedCity = newValue;
                _isManualThemeOverride = false; // Reset the override when changing locations
              });
              _fetchWeatherData(newValue);
            }
          },
        ),
      ),
    );
  }

  Widget _dateTimeInfo() {
    final textColor = _isDarkMode ? Colors.white : const Color(0xFF1E1E24);
    final subTextColor = _isDarkMode ? Colors.white60 : Colors.black45;

    return Column(
      children: [
        Text(
          DateFormat("h:mm a").format(_currentLocationTime),
          style: TextStyle(
            fontSize: 42,
            fontWeight: FontWeight.w300,
            color: textColor,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisSize: MainAxisSize.max,
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              DateFormat("EEEE, d MMMM").format(_currentLocationTime).toUpperCase(),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: subTextColor,
                letterSpacing: 1.5,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _weatherIcon() {
    final subTextColor = _isDarkMode ? Colors.white60 : Colors.black45;

    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          height: MediaQuery.sizeOf(context).height * 0.18,
          decoration: BoxDecoration(
            image: DecorationImage(
              image: NetworkImage("https://openweathermap.org/img/wn/${_weather?.weatherIcon}@4x.png"),
            ),
          ),
        ),
        Text(
          _weather?.weatherDescription?.toUpperCase() ?? "",
          style: TextStyle(
            color: subTextColor,
            fontSize: 13,
            fontWeight: FontWeight.w700,
            letterSpacing: 2.0,
          ),
        ),
      ],
    );
  }

  Widget _currentTemp() {
    final textColor = _isDarkMode ? Colors.white : const Color(0xFF1E1E24);

    return Text(
      "${_weather?.temperature?.celsius?.toStringAsFixed(0) ?? '--'}°",
      style: TextStyle(
        color: textColor,
        fontSize: 86,
        fontWeight: FontWeight.w200,
        height: 1.0,
      ),
    );
  }

  Widget _extraInfo() {
    final containerColor = _isDarkMode
        ? const Color(0xFF1E1B4B)
        : const Color(0xFF6366F1);

    String sunriseTime = "--:--";
    String sunsetTime = "--:--";

    // Grab raw API values directly, completely skipping package-level time parsing
    if (_weather != null && _weather!.toJson() != null) {
      final rawData = _weather!.toJson();
      final sys = rawData?['sys'];

      // OpenWeather returns the target city's timezone shift directly in seconds from UTC
      final int? apiTimezoneOffsetInSeconds = rawData?['timezone'];

      if (sys != null && apiTimezoneOffsetInSeconds != null) {
        final int? rawSunrise = sys['sunrise'];
        final int? rawSunset = sys['sunset'];

        if (rawSunrise != null) {
          // 1. Parse raw timestamp explicitly as pure UTC
          DateTime sunriseUtc = DateTime.fromMillisecondsSinceEpoch(rawSunrise * 1000, isUtc: true);
          // 2. Adjust strictly using the target city's own API offset value
          DateTime sunriseTargetLocal = sunriseUtc.add(Duration(seconds: apiTimezoneOffsetInSeconds));
          sunriseTime = DateFormat("h:mm a").format(sunriseTargetLocal);
        }

        if (rawSunset != null) {
          // 1. Parse raw timestamp explicitly as pure UTC
          DateTime sunsetUtc = DateTime.fromMillisecondsSinceEpoch(rawSunset * 1000, isUtc: true);
          // 2. Adjust strictly using the target city's own API offset value
          DateTime sunsetTargetLocal = sunsetUtc.add(Duration(seconds: apiTimezoneOffsetInSeconds));
          sunsetTime = DateFormat("h:mm a").format(sunsetTargetLocal);
        }
      }
    }

    return Container(
      height: MediaQuery.sizeOf(context).height * 0.18,
      width: MediaQuery.sizeOf(context).width * 0.86,
      decoration: BoxDecoration(
        color: containerColor,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: containerColor.withOpacity(0.25),
            blurRadius: 20,
            offset: const Offset(0, 10),
          )
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.max,
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _buildMetricItem("Max", "${_weather?.tempMax?.celsius?.toStringAsFixed(0) ?? '--'}°C"),
              _buildMetricItem("Min", "${_weather?.tempMin?.celsius?.toStringAsFixed(0) ?? '--'}°C"),
            ],
          ),
          Divider(color: Colors.white.withOpacity(0.15), thickness: 1, indent: 20, endIndent: 20),
          Row(
            mainAxisSize: MainAxisSize.max,
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _buildMetricItem("Wind", "${_weather?.windSpeed?.toStringAsFixed(1) ?? '--'} m/s"),
              _buildMetricItem("Humidity", "${_weather?.humidity?.toStringAsFixed(0) ?? '--'}%"),
            ],
          ),
          Divider(color: Colors.white.withOpacity(0.15), thickness: 1, indent: 20, endIndent: 20),
          Row(
            mainAxisSize: MainAxisSize.max,
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _buildMetricItem("Sunrise", sunriseTime),
              _buildMetricItem("Sunset", sunsetTime),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricItem(String label, String value) {
    return RichText(
      text: TextSpan(
        style: const TextStyle(color: Colors.white, fontSize: 15),
        children: [
          TextSpan(text: "$label: ", style: TextStyle(color: Colors.white.withOpacity(0.65), fontWeight: FontWeight.w400)),
          TextSpan(text: value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}