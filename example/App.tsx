import * as WeatherKit from 'expo-apple-weatherkit';
import type { CurrentWeather, DayWeather, HourWeather, WeatherAttribution } from 'expo-apple-weatherkit';
import { useEffect, useState } from 'react';
import { ActivityIndicator, Linking, Pressable, SafeAreaView, ScrollView, Text, View } from 'react-native';

const CITIES = [
  { name: 'Kano', latitude: 12.0022, longitude: 8.592 },
  { name: 'Lagos', latitude: 6.5244, longitude: 3.3792 },
  { name: 'London', latitude: 51.5072, longitude: -0.1276 },
  { name: 'Tokyo', latitude: 35.6764, longitude: 139.65 },
  { name: 'Invalid (lat 120)', latitude: 120, longitude: 0 },
];

export default function App() {
  const [weather, setWeather] = useState<CurrentWeather | null>(null);
  const [hourly, setHourly] = useState<HourWeather[]>([]);
  const [daily, setDaily] = useState<DayWeather[]>([]);
  const [attribution, setAttribution] = useState<WeatherAttribution | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(false);
  const [city, setCity] = useState<string | null>(null);

  useEffect(() => {
    WeatherKit.getAttribution().then(setAttribution).catch(() => {});
  }, []);

  async function load(c: (typeof CITIES)[number]) {
    setCity(c.name);
    setLoading(true);
    setError(null);
    setWeather(null);
    setHourly([]);
    setDaily([]);
    try {
      // Three native calls at once, like Promise.all in any JS app.
      const [current, hours, days] = await Promise.all([
        WeatherKit.getCurrentWeather(c),
        WeatherKit.getHourlyForecast(c, { hours: 12 }),
        WeatherKit.getDailyForecast(c),
      ]);
      setWeather(current);
      setHourly(hours);
      setDaily(days.slice(0, 7));
    } catch (e: any) {
      setError(`${e.code ?? 'ERROR'}\n${e.message}`);
    } finally {
      setLoading(false);
    }
  }

  return (
    <SafeAreaView style={s.screen}>
      <ScrollView contentContainerStyle={{ padding: 20 }}>
        <Text style={s.title}>expo-apple-weatherkit</Text>
        <Text style={s.muted}>isAvailable(): {String(WeatherKit.isAvailable())}</Text>

        <View style={s.row}>
          {CITIES.map((c) => (
            <Pressable key={c.name} style={[s.chip, city === c.name && s.chipOn]} onPress={() => load(c)}>
              <Text style={city === c.name ? s.chipTextOn : undefined}>{c.name}</Text>
            </Pressable>
          ))}
        </View>

        {loading && <ActivityIndicator style={{ marginTop: 30 }} />}

        {error && (
          <View style={[s.card, s.errorCard]}>
            <Text style={s.errorText}>{error}</Text>
          </View>
        )}

        {weather && (
          <View style={s.card}>
            <Text style={s.temp}>{Math.round(weather.temperature)}°C</Text>
            <Text style={s.cond}>{weather.conditionDescription}</Text>
            <Text style={s.muted}>Feels like {Math.round(weather.apparentTemperature)}°C</Text>
            <View style={s.grid}>
              <Stat label="Humidity" value={`${Math.round(weather.humidity * 100)}%`} />
              <Stat label="Wind" value={`${Math.round(weather.windSpeed)} km/h`} />
              <Stat label="UV index" value={String(weather.uvIndex)} />
              <Stat label="Daylight" value={weather.isDaylight ? 'Yes' : 'No'} />
            </View>
            <Text style={s.mono}>{JSON.stringify(weather, null, 2)}</Text>
          </View>
        )}

        {hourly.length > 0 && (
          <View style={s.card}>
            <Text style={s.section}>Next 12 hours</Text>
            <ScrollView horizontal showsHorizontalScrollIndicator={false}>
              {hourly.map((h) => (
                <View key={h.date} style={s.hour}>
                  <Text style={s.muted}>{time(h.date)}</Text>
                  <Text style={s.statValue}>{Math.round(h.temperature)}°</Text>
                  <Text style={s.small}>{Math.round(h.precipitationChance * 100)}% 💧</Text>
                </View>
              ))}
            </ScrollView>
          </View>
        )}

        {daily.length > 0 && (
          <View style={s.card}>
            <Text style={s.section}>7 days</Text>
            {daily.map((d) => (
              <View key={d.date} style={s.day}>
                <Text style={{ width: 50 }}>{new Date(d.date).toLocaleDateString(undefined, { weekday: 'short' })}</Text>
                <Text style={[s.small, { flex: 1 }]}>{d.conditionDescription}</Text>
                <Text style={s.muted}>{Math.round(d.lowTemperature)}°</Text>
                <Text style={[s.statValue, { width: 44, textAlign: 'right' }]}>{Math.round(d.highTemperature)}°</Text>
              </View>
            ))}
            <Text style={[s.small, { marginTop: 8 }]}>
              Sunrise {daily[0].sunrise ? time(daily[0].sunrise) : '—'} · Sunset {daily[0].sunset ? time(daily[0].sunset) : '—'} (today, your time zone)
            </Text>
          </View>
        )}

        {attribution && (
          <Pressable onPress={() => Linking.openURL(attribution.legalPageURL)}>
            <Text style={s.attribution}> {attribution.serviceName} · Legal attribution</Text>
          </Pressable>
        )}
      </ScrollView>
    </SafeAreaView>
  );
}

function time(ms: number) {
  return new Date(ms).toLocaleTimeString(undefined, { hour: 'numeric', minute: '2-digit' });
}

function Stat({ label, value }: { label: string; value: string }) {
  return (
    <View style={s.stat}>
      <Text style={s.muted}>{label}</Text>
      <Text style={s.statValue}>{value}</Text>
    </View>
  );
}

const s = {
  screen: { flex: 1, backgroundColor: '#f2f3f7' },
  title: { fontSize: 28, fontWeight: '700' as const, marginBottom: 4 },
  muted: { color: '#6b7280' },
  row: { flexDirection: 'row' as const, flexWrap: 'wrap' as const, gap: 8, marginTop: 16 },
  chip: { paddingHorizontal: 14, paddingVertical: 8, borderRadius: 20, backgroundColor: '#fff' },
  chipOn: { backgroundColor: '#f05138' },
  chipTextOn: { color: '#fff', fontWeight: '600' as const },
  card: { marginTop: 20, backgroundColor: '#fff', borderRadius: 16, padding: 20 },
  errorCard: { backgroundColor: '#fdecec' },
  errorText: { color: '#b42318', fontFamily: 'Menlo' },
  temp: { fontSize: 56, fontWeight: '200' as const },
  cond: { fontSize: 20, marginBottom: 4 },
  grid: { flexDirection: 'row' as const, flexWrap: 'wrap' as const, marginTop: 16, gap: 12 },
  stat: { width: '45%' as const },
  statValue: { fontSize: 18, fontWeight: '600' as const },
  section: { fontSize: 17, fontWeight: '600' as const, marginBottom: 12 },
  small: { fontSize: 12, color: '#6b7280' },
  hour: { alignItems: 'center' as const, marginRight: 18, gap: 4 },
  day: { flexDirection: 'row' as const, alignItems: 'center' as const, paddingVertical: 6, gap: 8 },
  mono: { fontFamily: 'Menlo', fontSize: 11, color: '#374151', marginTop: 16 },
  attribution: { marginTop: 24, textAlign: 'center' as const, color: '#6b7280', textDecorationLine: 'underline' as const },
};
