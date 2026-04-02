import { View, StyleSheet, TouchableOpacity, Text, I18nManager, Modal, Animated, Vibration, Platform, AppState, NativeModules, Alert, Linking } from 'react-native';
import { useState, useEffect, useRef, useCallback, useMemo } from 'react';
import { Ionicons } from '@expo/vector-icons';
import { useAudioPlayer, useAudioPlayerStatus, setAudioModeAsync } from 'expo-audio';
import Constants from 'expo-constants';
import moviesList from '../data/movies.json';
import playsList from '../data/plays.json';
import songsList from '../data/songs.json';
import seriesList from '../data/series.json';

// Force RTL layout
I18nManager.allowRTL(true);
I18nManager.forceRTL(true);

interface Item {
  title: string;
  category: 'movies' | 'plays' | 'songs' | 'series';
}

interface CategorySettings {
  movies: boolean;
  plays: boolean;
  songs: boolean;
  series: boolean;
}

const movies: Item[] = (moviesList as string[]).map(title => ({
  title,
  category: 'movies',
}));

const plays: Item[] = (playsList as string[]).map(title => ({
  title,
  category: 'plays',
}));

const songs: Item[] = (songsList as string[]).map(title => ({
  title,
  category: 'songs',
}));

const series: Item[] = (seriesList as string[]).map(title => ({
  title,
  category: 'series',
}));

const CATEGORY_EMOJI: Record<Item['category'], string> = {
  movies: '🎥',
  plays: '🎭',
  songs: '🎵',
  series: '📺',
};

const allItems = [...movies, ...plays, ...songs, ...series];
const TIME_UP_SOUND = require('../assets/sounds/time-up.mp3');
const TIMER_MIN_MINUTES = 1;
const TIMER_STEP_MINUTES = 1;
const TIME_UP_VIBRATION_PATTERN = [0, 500, 250, 500, 250, 500];

type AdMobExtraConfig = {
  androidBannerId?: string;
  iosBannerId?: string;
};

type ExpoConfigWithAdMob = {
  extra?: {
    adMob?: AdMobExtraConfig;
    support?: {
      bugReportEmail?: string;
      bugReportUrl?: string;
    };
  };
};

type GoogleMobileAdsModule = typeof import('react-native-google-mobile-ads');
type BannerAdInstance = InstanceType<GoogleMobileAdsModule['BannerAd']>;

const DEFAULT_ADAPTIVE_BANNER_TEST_ID =
  Platform.select({
    ios: 'ca-app-pub-3940256099942544/2435281174',
    android: 'ca-app-pub-3940256099942544/9214589741',
    default: 'ca-app-pub-3940256099942544/9214589741',
  }) ?? 'ca-app-pub-3940256099942544/9214589741';

const googleMobileAdsModule: GoogleMobileAdsModule | null = (() => {
  if (!NativeModules?.RNGoogleMobileAdsModule) {
    if (__DEV__) {
      console.warn(
        'RNGoogleMobileAdsModule is not available. This usually happens when running inside Expo Go. Ads will be disabled until a development build is used.',
      );
    }
    return null;
  }

  try {
    return require('react-native-google-mobile-ads') as GoogleMobileAdsModule;
  } catch (error) {
    console.warn('Failed to load react-native-google-mobile-ads. Ads will be disabled.', error);
    return null;
  }
})();

export default function App() {
  const [item, setItem] = useState<Item | null>(null);
  const [timeLeft, setTimeLeft] = useState<number>(0);
  const [timerMinutes, setTimerMinutes] = useState<number>(2);
  const [showSettings, setShowSettings] = useState<boolean>(false);
  const [showTimeUp, setShowTimeUp] = useState<boolean>(false);
  const [categorySettings, setCategorySettings] = useState<CategorySettings>({
    movies: true,
    plays: true,
    songs: true,
    series: true,
  });
  const flashAnim = useRef(new Animated.Value(0)).current;
  const flashAnimationRef = useRef<Animated.CompositeAnimation | null>(null);
  const timeUpPlayer = useAudioPlayer(TIME_UP_SOUND, { keepAudioSessionActive: false });
  const adsAreSupported = Boolean(googleMobileAdsModule);
  const mobileAds = googleMobileAdsModule?.MobileAds;
  const BannerAdComponent = googleMobileAdsModule?.BannerAd ?? null;
  const testBannerUnitId =
    googleMobileAdsModule?.TestIds?.ADAPTIVE_BANNER ?? DEFAULT_ADAPTIVE_BANNER_TEST_ID;
  const bannerRef = useRef<BannerAdInstance | null>(null);
  const bannerAdUnitId = useMemo(() => {
    if (!adsAreSupported) {
      return null;
    }

    if (__DEV__) {
      return testBannerUnitId;
    }

    const expoConfig =
      (Constants?.expoConfig as ExpoConfigWithAdMob | undefined) ??
      (Constants?.manifest as ExpoConfigWithAdMob | null) ??
      undefined;

    const adMobConfig = expoConfig?.extra?.adMob;
    const id =
      Platform.OS === 'ios' ? adMobConfig?.iosBannerId : adMobConfig?.androidBannerId;

    if (id) {
      return id;
    }

    console.warn('AdMob banner unit ID is missing. Add it under extra.adMob in app.json.');
    return null;
  }, [adsAreSupported, testBannerUnitId]);
  const shouldRenderBannerAd = Boolean(
    adsAreSupported && typeof bannerAdUnitId === 'string' && BannerAdComponent,
  );
  const supportConfig = useMemo(() => {
    const expoConfig =
      (Constants?.expoConfig as ExpoConfigWithAdMob | undefined) ??
      (Constants?.manifest as ExpoConfigWithAdMob | null) ??
      undefined;

    return expoConfig?.extra?.support;
  }, []);
  const embeddedManifestVersion =
    (Constants?.manifest as { version?: string } | null | undefined)?.version;
  const appVersion =
    Constants.expoConfig?.version ?? Constants.nativeAppVersion ?? embeddedManifestVersion ?? 'unknown';
  const bugReportUrl = useMemo(() => {
    const bugReportEmail = supportConfig?.bugReportEmail;

    if (bugReportEmail) {
      const subject = encodeURIComponent(`Bedoon Kalaam bug report v${appVersion}`);
      return `mailto:${bugReportEmail}?subject=${subject}`;
    }

    return supportConfig?.bugReportUrl ?? null;
  }, [appVersion, supportConfig]);

  useEffect(() => {
    const configureAudio = async () => {
      try {
        await setAudioModeAsync({
          playsInSilentMode: true,
          interruptionMode: 'doNotMix',
          interruptionModeAndroid: 'doNotMix',
          allowsRecording: false,
          shouldPlayInBackground: false,
          shouldRouteThroughEarpiece: false,
        });
      } catch (error) {
        console.warn('Failed to configure audio mode', error);
      }
    };

    configureAudio();
  }, []);

  useEffect(() => {
    if (!mobileAds) {
      return;
    }

    mobileAds()
      .initialize()
      .catch(error => {
        console.warn('Failed to initialize Google Mobile Ads SDK', error);
      });
  }, [mobileAds]);

  useAppForegroundEffect(() => {
    // Reload banner ads when returning to foreground to avoid empty views on iOS WKWebView.
    if (Platform.OS === 'ios' && shouldRenderBannerAd) {
      bannerRef.current?.load?.();
    }
  });

  useEffect(() => {
    let timer: ReturnType<typeof setInterval> | undefined;
    
    if (timeLeft > 0) {
      timer = setInterval(() => {
        setTimeLeft(prev => prev - 1);
      }, 1000);
    }

    return () => {
      if (timer) {
        clearInterval(timer);
      }
    };
  }, [timeLeft]);

  const stopFlashAnimation = useCallback(() => {
    if (flashAnimationRef.current) {
      flashAnimationRef.current.stop();
      flashAnimationRef.current = null;
    }
    flashAnim.setValue(0);
  }, [flashAnim]);

  const startFlashAnimation = useCallback(() => {
    stopFlashAnimation();

    flashAnimationRef.current = Animated.loop(
      Animated.sequence([
        Animated.timing(flashAnim, {
          toValue: 1,
          duration: 450,
          useNativeDriver: true,
        }),
        Animated.timing(flashAnim, {
          toValue: 0,
          duration: 450,
          useNativeDriver: true,
        }),
      ]),
    );

    flashAnimationRef.current.start();
  }, [flashAnim, stopFlashAnimation]);

  const timeUpStatus = useAudioPlayerStatus(timeUpPlayer);

  const playTimeUpSound = useCallback(async () => {
    if (!timeUpPlayer || !timeUpStatus) {
      return;
    }

    try {
      if (!timeUpStatus.isLoaded) {
        return;
      }

      if (timeUpStatus.playing) {
        timeUpPlayer.pause();
      }

      await timeUpPlayer.seekTo(0);
      timeUpPlayer.play();
    } catch (error) {
      console.warn('Failed to play time up sound', error);
    }
  }, [timeUpPlayer, timeUpStatus]);

  useEffect(() => {
    if (timeLeft === 0 && item) {
      if (!showTimeUp) {
        setShowTimeUp(true);
        startFlashAnimation();
        playTimeUpSound();
        Vibration.vibrate(TIME_UP_VIBRATION_PATTERN);
      }
    } else {
      if (showTimeUp) {
        setShowTimeUp(false);
      }
      stopFlashAnimation();
      Vibration.cancel();
    }

    return () => {
      stopFlashAnimation();
      Vibration.cancel();
    };
  }, [
    timeLeft,
    item,
    showTimeUp,
    startFlashAnimation,
    stopFlashAnimation,
    playTimeUpSound,
  ]);

  const getRandomItem = () => {
    stopFlashAnimation();
    setShowTimeUp(false);

    // Filter items based on enabled categories
    const enabledItems = allItems.filter(item => categorySettings[item.category]);

    if (enabledItems.length === 0) {
      return; // Don't select if no categories are enabled
    }

    const randomIndex = Math.floor(Math.random() * enabledItems.length);
    setItem(enabledItems[randomIndex]);
    setTimeLeft(timerMinutes * 60);
  };

  const formatTime = (seconds: number): string => {
    const mins = Math.floor(seconds / 60);
    const secs = seconds % 60;
    return `${mins}:${secs.toString().padStart(2, '0')}`;
  };

  const toggleCategory = (category: keyof CategorySettings) => {
    setCategorySettings(prev => ({
      ...prev,
      [category]: !prev[category]
    }));
  };

  const getCategoryTitle = (category: string) => {
    switch (category) {
      case 'movies': return 'فيلم';
      case 'plays': return 'مسرحية';
      case 'songs': return 'أغنية';
      case 'series': return 'مسلسل';
    }
  };

  const getCategoryEmoji = (category: Item['category']) => CATEGORY_EMOJI[category];
  
  const adjustTimer = (deltaMinutes: number) => {
    setTimerMinutes(prev => {
      const nextMinutes = Math.max(TIMER_MIN_MINUTES, prev + deltaMinutes);
      setTimeLeft(current => (current > 0 ? Math.min(current, nextMinutes * 60) : current));
      return nextMinutes;
    });
  };

  const handleContactUsPress = useCallback(async () => {
    if (!bugReportUrl) {
      Alert.alert('لا يوجد بريد للتواصل', 'أضف support.bugReportEmail إلى app.json لتفعيل زر الإبلاغ.');
      return;
    }

    try {
      await Linking.openURL(bugReportUrl);
      setShowSettings(false);
    } catch (error) {
      console.warn('Failed to open bug report URL', error);
      Alert.alert('تعذر فتح البريد الإلكتروني', 'تأكد من وجود تطبيق بريد إلكتروني على الجهاز.');
    }
  }, [bugReportUrl]);

  const flashOpacity = flashAnim.interpolate({
    inputRange: [0, 1],
    outputRange: [0.6, 1],
  });

  const flashScale = flashAnim.interpolate({
    inputRange: [0, 1],
    outputRange: [0.95, 1.05],
  });

  return (
    <View style={styles.container}>
      {shouldRenderBannerAd && BannerAdComponent && (
        <View style={styles.adContainer}>
          <BannerAdComponent
            ref={bannerRef}
            unitId={bannerAdUnitId!}
            size="ANCHORED_ADAPTIVE_BANNER"
          />
        </View>
      )}

      <TouchableOpacity 
        style={styles.settingsIcon}
        onPress={() => setShowSettings(true)}
      >
        <Ionicons name="settings-outline" size={32} color="#4A90E2" />
      </TouchableOpacity>

      {timeLeft > 0 && (
        <Text style={styles.timer}>{formatTime(timeLeft)}</Text>
      )}
      {showTimeUp && (
        <Animated.View
          style={[
            styles.timeUpContainer,
            {
              opacity: flashOpacity,
              transform: [{ scale: flashScale }],
            },
          ]}
        >
          <Ionicons name="alarm-outline" size={32} color="#E53935" style={styles.timeUpIcon} />
          <Text style={styles.timeUpText}>انتهى الوقت!</Text>
        </Animated.View>
      )}
      {item ? (
        <View style={styles.itemContainer}>
          <View style={styles.itemTextContainer}>
            <Text style={styles.category}>{getCategoryTitle(item.category)}</Text>
            <Text style={styles.title}>{item.title}</Text>
          </View>
          <Text style={styles.categoryEmoji}>{getCategoryEmoji(item.category)}</Text>
        </View>
      ) : (
        <Text style={styles.placeholder}>اضغط على الزر للحصول على اقتراح</Text>
      )}
      
      <TouchableOpacity 
        style={[styles.button, styles.primaryButton]}
        onPress={getRandomItem}
      >
        <Text style={[styles.buttonText, styles.primaryButtonText]}>
          اقتراح آخر
        </Text>
      </TouchableOpacity>

      <Modal
        visible={showSettings}
        transparent={true}
        animationType="slide"
        onRequestClose={() => setShowSettings(false)}
      >
        <View style={styles.modalOverlay}>
          <View style={styles.modalContent}>
            <Text style={styles.modalTitle}>اختر الفئات</Text>
            
                <TouchableOpacity 
                  style={[styles.categoryToggle, categorySettings.movies && styles.categoryToggleActive]}
                  onPress={() => toggleCategory('movies')}
                >
                  <View style={styles.categoryToggleContent}>
                    <View style={styles.categoryToggleLabelGroup}>
                      <Text style={[styles.categoryToggleText, categorySettings.movies && styles.categoryToggleTextActive]}>
                        أفلام
                      </Text>
                      <Text style={styles.categoryToggleEmoji}>{getCategoryEmoji('movies')}</Text>
                    </View>
                    <View style={styles.categoryToggleCheck}>
                      {categorySettings.movies ? (
                        <Ionicons name="checkmark-circle" size={24} color="#FF6B6B" />
                      ) : (
                        <Ionicons name="ellipse-outline" size={24} color="#888888" />
                      )}
                    </View>
                  </View>
                </TouchableOpacity>

                <TouchableOpacity 
                  style={[styles.categoryToggle, categorySettings.plays && styles.categoryToggleActive]}
                  onPress={() => toggleCategory('plays')}
                >
                  <View style={styles.categoryToggleContent}>
                    <View style={styles.categoryToggleLabelGroup}>
                      <Text style={[styles.categoryToggleText, categorySettings.plays && styles.categoryToggleTextActive]}>
                        مسرحيات
                      </Text>
                      <Text style={styles.categoryToggleEmoji}>{getCategoryEmoji('plays')}</Text>
                    </View>
                    <View style={styles.categoryToggleCheck}>
                      {categorySettings.plays ? (
                        <Ionicons name="checkmark-circle" size={24} color="#FF6B6B" />
                      ) : (
                        <Ionicons name="ellipse-outline" size={24} color="#888888" />
                      )}
                    </View>
                  </View>
                </TouchableOpacity>

                <TouchableOpacity 
                  style={[styles.categoryToggle, categorySettings.series && styles.categoryToggleActive]}
                  onPress={() => toggleCategory('series')}
                >
                  <View style={styles.categoryToggleContent}>
                    <View style={styles.categoryToggleLabelGroup}>
                      <Text style={[styles.categoryToggleText, categorySettings.series && styles.categoryToggleTextActive]}>
                        مسلسلات
                      </Text>
                      <Text style={styles.categoryToggleEmoji}>{getCategoryEmoji('series')}</Text>
                    </View>
                    <View style={styles.categoryToggleCheck}>
                      {categorySettings.series ? (
                        <Ionicons name="checkmark-circle" size={24} color="#FF6B6B" />
                      ) : (
                        <Ionicons name="ellipse-outline" size={24} color="#888888" />
                      )}
                    </View>
                  </View>
                </TouchableOpacity>

                <TouchableOpacity 
                  style={[styles.categoryToggle, categorySettings.songs && styles.categoryToggleActive]}
                  onPress={() => toggleCategory('songs')}
                >
                  <View style={styles.categoryToggleContent}>
                    <View style={styles.categoryToggleLabelGroup}>
                      <Text style={[styles.categoryToggleText, categorySettings.songs && styles.categoryToggleTextActive]}>
                        أغاني
                      </Text>
                      <Text style={styles.categoryToggleEmoji}>{getCategoryEmoji('songs')}</Text>
                    </View>
                    <View style={styles.categoryToggleCheck}>
                      {categorySettings.songs ? (
                        <Ionicons name="checkmark-circle" size={24} color="#FF6B6B" />
                      ) : (
                        <Ionicons name="ellipse-outline" size={24} color="#888888" />
                      )}
                    </View>
                  </View>
                </TouchableOpacity>

            <View style={styles.timerSection}>
              <Text style={styles.timerLabel}>مدة المؤقت (بالدقائق)</Text>
              <View style={styles.timerStepper}>
                <TouchableOpacity
                  style={[
                    styles.stepperButton,
                    timerMinutes === TIMER_MIN_MINUTES && styles.stepperButtonDisabled
                  ]}
                  onPress={() => adjustTimer(-TIMER_STEP_MINUTES)}
                  disabled={timerMinutes === TIMER_MIN_MINUTES}
                >
                  <Ionicons name="remove-outline" size={20} color="#FFFFFF" />
                </TouchableOpacity>
                <Text style={styles.timerValue}>{timerMinutes}</Text>
                <TouchableOpacity
                  style={styles.stepperButton}
                  onPress={() => adjustTimer(TIMER_STEP_MINUTES)}
                >
                  <Ionicons name="add-outline" size={20} color="#FFFFFF" />
                </TouchableOpacity>
              </View>
              <Text style={styles.timerHint}>سيبدأ العد التنازلي من القيمة المحددة عند اختيار عنصر جديد.</Text>
            </View>

            <TouchableOpacity
              style={styles.contactButton}
              onPress={handleContactUsPress}
            >
              <Ionicons name="bug-outline" size={18} color="#4A90E2" />
              <Text style={styles.contactButtonText}>الإبلاغ عن مشكلة</Text>
            </TouchableOpacity>

            <TouchableOpacity 
              style={[styles.button, styles.closeButton]}
              onPress={() => setShowSettings(false)}
            >
              <Text style={styles.buttonText}>
                إغلاق
              </Text>
            </TouchableOpacity>
          </View>
        </View>
      </Modal>
    </View>
  );
}

function useAppForegroundEffect(callback: () => void) {
  useEffect(() => {
    const subscription = AppState.addEventListener('change', state => {
      if (state === 'active') {
        callback();
      }
    });

    return () => {
      subscription.remove();
    };
  }, [callback]);
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: '#FFFFFF',
    alignItems: 'center',
    justifyContent: 'flex-start',
    paddingHorizontal: 20,
    paddingTop: 40,
    paddingBottom: 20,
  },
  settingsIcon: {
    alignSelf: 'flex-end',
    padding: 10,
    borderRadius: 20,
    backgroundColor: '#FFFFFF',
    marginBottom: 24,
    shadowColor: '#000000',
    shadowOffset: {
      width: 0,
      height: 2,
    },
    shadowOpacity: 0.2,
    shadowRadius: 4,
    elevation: 3,
  },
  timer: {
    fontSize: 96,
    fontWeight: 'bold',
    color: '#777777',
    marginBottom: 48,
    letterSpacing: 3,
    fontFamily: 'System',
  },
  itemContainer: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    marginBottom: 30,
    paddingHorizontal: 28,
    paddingVertical: 32,
    borderRadius: 15,
    backgroundColor: '#FFFFFF',
    width: '100%',
    minHeight: 220,
    shadowColor: '#000000', // Neutral drop shadow
    shadowOffset: {
      width: 0,
      height: 4,
    },
    shadowOpacity: 0.2,
    shadowRadius: 8,
    elevation: 5,
  },
  itemTextContainer: {
    flex: 1,
    alignItems: 'center',
  },
  categoryEmoji: {
    fontSize: 56,
    marginLeft: 16,
  },
  category: {
    fontSize: 20,
    color: '#4A90E2',
    fontWeight: '500',
    marginBottom: 10,
    writingDirection: 'rtl',
  },
  title: {
    fontSize: 32,
    fontWeight: 'bold',
    textAlign: 'center',
    marginBottom: 20,
    writingDirection: 'rtl',
    color: '#000000',
  },
  placeholder: {
    fontSize: 25,
    color: '#4A90E2', // Bright blue text
    textAlign: 'center',
    marginTop: 30,
    marginBottom: 30,
    writingDirection: 'rtl',
  },
  timeUpContainer: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    backgroundColor: '#FFFFFF',
    paddingHorizontal: 24,
    paddingVertical: 16,
    borderRadius: 14,
    borderWidth: 2,
    borderColor: '#E53935',
    shadowColor: '#000000',
    shadowOffset: {
      width: 0,
      height: 6,
    },
    shadowOpacity: 0.35,
    shadowRadius: 10,
    elevation: 7,
    marginBottom: 40,
  },
  timeUpIcon: {
    marginStart: 12,
  },
  timeUpText: {
    color: '#E53935',
    fontSize: 30,
    fontWeight: '800',
    letterSpacing: 1,
    writingDirection: 'rtl',
  },
  button: {
    backgroundColor: '#FF6B6B', // Warm coral red button
    padding: 15,
    borderRadius: 12,
    width: '100%',
    shadowColor: '#000000', // Neutral drop shadow
    shadowOffset: {
      width: 0,
      height: 4,
    },
    shadowOpacity: 0.3,
    shadowRadius: 8,
    elevation: 5,
  },
  primaryButton: {
    paddingVertical: 26,
    paddingHorizontal: 32,
    borderRadius: 22,
    marginTop: 32,
  },
  buttonText: {
    color: 'white',
    fontSize: 18,
    fontWeight: 'bold',
    textAlign: 'center',
    writingDirection: 'rtl',
  },
  primaryButtonText: {
    fontSize: 22,
  },
  modalOverlay: {
    flex: 1,
    backgroundColor: '#FFFFFF',
    justifyContent: 'center',
    alignItems: 'center',
  },
  modalContent: {
    backgroundColor: '#FFFFFF',
    borderRadius: 20,
    padding: 20,
    width: '80%',
    alignItems: 'center',
  },
  modalTitle: {
    fontSize: 24,
    fontWeight: 'bold',
    color: '#FF6B6B',
    marginBottom: 20,
    writingDirection: 'rtl',
  },
  categoryToggle: {
    width: '100%',
    padding: 15,
    borderRadius: 12,
    backgroundColor: '#FFFFFF',
    marginBottom: 10,
    borderWidth: 2,
    borderColor: '#EEEEEE',
  },
  categoryToggleActive: {
    backgroundColor: '#FFFFFF',
    borderColor: '#FF6B6B',
    shadowColor: '#000000',
    shadowOffset: {
      width: 0,
      height: 2,
    },
    shadowOpacity: 0.3,
    shadowRadius: 3,
    elevation: 3,
  },
  categoryToggleContent: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    width: '100%',
  },
  categoryToggleCheck: {
    minWidth: 32,
    alignItems: 'flex-end',
  },
  categoryToggleLabelGroup: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'flex-end',
  },
  categoryToggleText: {
    fontSize: 18,
    color: '#666666',
    writingDirection: 'rtl',
    fontWeight: '400',
    textAlign: 'right',
    marginLeft: 8,
  },
  categoryToggleTextActive: {
    color: '#FF6B6B',
  },
  categoryToggleEmoji: {
    fontSize: 32,
    marginLeft: 8,
  },
  closeButton: {
    marginTop: 20,
    backgroundColor: '#4A90E2',
  },
  timerSection: {
    width: '100%',
    marginTop: 20,
    padding: 16,
    borderRadius: 12,
    backgroundColor: '#FFFFFF',
    borderWidth: 1,
    borderColor: '#E0E7FF',
  },
  timerLabel: {
    fontSize: 16,
    fontWeight: '600',
    color: '#4A90E2',
    marginBottom: 12,
    textAlign: 'right',
    writingDirection: 'rtl',
  },
  timerStepper: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    backgroundColor: '#FFFFFF',
    borderRadius: 10,
    paddingHorizontal: 12,
    paddingVertical: 8,
    borderWidth: 1,
    borderColor: '#E0E7FF',
  },
  stepperButton: {
    backgroundColor: '#4A90E2',
    borderRadius: 8,
    padding: 8,
  },
  stepperButtonDisabled: {
    backgroundColor: '#A9B8D9',
  },
  timerValue: {
    fontSize: 22,
    fontWeight: '700',
    color: '#4A90E2',
  },
  timerHint: {
    marginTop: 8,
    fontSize: 12,
    color: '#6B7A99',
    textAlign: 'right',
    writingDirection: 'rtl',
    lineHeight: 16,
  },
  contactButton: {
    marginTop: 12,
    paddingVertical: 10,
    paddingHorizontal: 14,
    borderRadius: 999,
    backgroundColor: '#F7FAFF',
    borderWidth: 1,
    borderColor: '#D7E4FF',
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    gap: 8,
  },
  contactButtonText: {
    fontSize: 14,
    fontWeight: '600',
    color: '#4A90E2',
    textAlign: 'center',
    writingDirection: 'rtl',
  },
  adContainer: {
    width: '100%',
    alignItems: 'center',
    marginBottom: 16,
  },
});
