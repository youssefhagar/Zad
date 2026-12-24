/// Built-in city list for manual selection (approximate city-centre coordinates).
class City {
  const City(this.ar, this.en, this.lat, this.lon, this.tz);
  final String ar, en;
  final double lat, lon;
  final String tz;
}

const cities = <City>[
  City('القاهرة', 'Cairo', 30.0444, 31.2357, 'Africa/Cairo'),
  City('الإسكندرية', 'Alexandria', 31.2001, 29.9187, 'Africa/Cairo'),
  City('مكة المكرمة', 'Makkah', 21.4225, 39.8262, 'Asia/Riyadh'),
  City('المدينة المنورة', 'Madinah', 24.4672, 39.6111, 'Asia/Riyadh'),
  City('الرياض', 'Riyadh', 24.7136, 46.6753, 'Asia/Riyadh'),
  City('جدة', 'Jeddah', 21.4858, 39.1925, 'Asia/Riyadh'),
  City('دبي', 'Dubai', 25.2048, 55.2708, 'Asia/Dubai'),
  City('أبو ظبي', 'Abu Dhabi', 24.4539, 54.3773, 'Asia/Dubai'),
  City('الدوحة', 'Doha', 25.2854, 51.531, 'Asia/Qatar'),
  City('الكويت', 'Kuwait City', 29.3759, 47.9774, 'Asia/Kuwait'),
  City('المنامة', 'Manama', 26.2285, 50.586, 'Asia/Bahrain'),
  City('مسقط', 'Muscat', 23.588, 58.3829, 'Asia/Muscat'),
  City('عمّان', 'Amman', 31.9454, 35.9284, 'Asia/Amman'),
  City('القدس', 'Jerusalem', 31.7683, 35.2137, 'Asia/Jerusalem'),
  City('بيروت', 'Beirut', 33.8938, 35.5018, 'Asia/Beirut'),
  City('دمشق', 'Damascus', 33.5138, 36.2765, 'Asia/Damascus'),
  City('بغداد', 'Baghdad', 33.3152, 44.3661, 'Asia/Baghdad'),
  City('صنعاء', "Sana'a", 15.3694, 44.191, 'Asia/Aden'),
  City('الخرطوم', 'Khartoum', 15.5007, 32.5599, 'Africa/Khartoum'),
  City('طرابلس', 'Tripoli', 32.8872, 13.1913, 'Africa/Tripoli'),
  City('تونس', 'Tunis', 36.8065, 10.1815, 'Africa/Tunis'),
  City('الجزائر', 'Algiers', 36.7538, 3.0588, 'Africa/Algiers'),
  City('الرباط', 'Rabat', 34.0209, -6.8416, 'Africa/Casablanca'),
  City('الدار البيضاء', 'Casablanca', 33.5731, -7.5898, 'Africa/Casablanca'),
  City('إسطنبول', 'Istanbul', 41.0082, 28.9784, 'Europe/Istanbul'),
  City('أنقرة', 'Ankara', 39.9334, 32.8597, 'Europe/Istanbul'),
  City('طهران', 'Tehran', 35.6892, 51.389, 'Asia/Tehran'),
  City('كراتشي', 'Karachi', 24.8607, 67.0011, 'Asia/Karachi'),
  City('لاهور', 'Lahore', 31.5204, 74.3587, 'Asia/Karachi'),
  City('دكا', 'Dhaka', 23.8103, 90.4125, 'Asia/Dhaka'),
  City('جاكرتا', 'Jakarta', -6.2088, 106.8456, 'Asia/Jakarta'),
  City('كوالالمبور', 'Kuala Lumpur', 3.139, 101.6869, 'Asia/Kuala_Lumpur'),
  City('لندن', 'London', 51.5074, -0.1278, 'Europe/London'),
  City('باريس', 'Paris', 48.8566, 2.3522, 'Europe/Paris'),
  City('برلين', 'Berlin', 52.52, 13.405, 'Europe/Berlin'),
  City('نيويورك', 'New York', 40.7128, -74.006, 'America/New_York'),
  City('تورونتو', 'Toronto', 43.6532, -79.3832, 'America/Toronto'),
  City('سيدني', 'Sydney', -33.8688, 151.2093, 'Australia/Sydney'),
];
