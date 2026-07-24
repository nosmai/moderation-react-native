import { useEffect, useState } from 'react';
import {
  ActivityIndicator,
  Button,
  Image,
  PermissionsAndroid,
  Platform,
  ScrollView,
  StyleSheet,
  Text,
  TextInput,
  View,
} from 'react-native';
import { launchImageLibrary } from 'react-native-image-picker';
import {
  NosmaiCameraPreview,
  NosmaiModeration,
  type NosmaiResult,
  type NosmaiTextResult,
  type NosmaiVideoResult,
} from '@nosmai/moderation-react-native';

// License keys are platform-bound. Register one per platform for this app's
// bundle id / package name (nosmai.moderationreactnative.example).
const LICENSE_KEY =
  Platform.select({
    ios: 'NOSMAI-XXXX', // <- put your iOS key here
    android: 'NOSMAI-XXXX', // <- put your Android key here
  }) ?? '';

const pathFromUri = (uri: string) => uri.replace('file://', '');

export default function App() {
  const [ready, setReady] = useState(false);
  const [status, setStatus] = useState('Initializing...');

  // text
  const [message, setMessage] = useState('');
  const [textBusy, setTextBusy] = useState(false);
  const [textResult, setTextResult] = useState<NosmaiTextResult | null>(null);

  // image
  const [imageUri, setImageUri] = useState<string | null>(null);
  const [imageBusy, setImageBusy] = useState(false);
  const [imageResult, setImageResult] = useState<NosmaiResult | null>(null);

  // video
  const [videoBusy, setVideoBusy] = useState(false);
  const [videoResult, setVideoResult] = useState<NosmaiVideoResult | null>(
    null
  );

  // live camera
  const [liveOn, setLiveOn] = useState(false);
  const [liveResult, setLiveResult] = useState<NosmaiResult | null>(null);

  useEffect(() => {
    (async () => {
      const init = await NosmaiModeration.initialize(LICENSE_KEY, [
        'nsfw',
        'text',
      ]);
      if (!init.success) {
        setStatus(`License failed: ${init.error ?? ''}`);
        return;
      }
      await NosmaiModeration.initializeText();
      setReady(true);
      setStatus('Ready.');
    })();
    return () => NosmaiModeration.shutdown();
  }, []);

  const moderateText = async () => {
    if (!message.trim()) return;
    setTextBusy(true);
    try {
      setTextResult(await NosmaiModeration.moderateText(message.trim()));
    } finally {
      setTextBusy(false);
    }
  };

  const pickImage = async () => {
    const res = await launchImageLibrary({ mediaType: 'photo' });
    const uri = res.assets?.[0]?.uri;
    if (!uri) return;
    setImageUri(uri);
    setImageBusy(true);
    try {
      setImageResult(await NosmaiModeration.analyzeImage(pathFromUri(uri)));
    } finally {
      setImageBusy(false);
    }
  };

  const pickVideo = async () => {
    const res = await launchImageLibrary({ mediaType: 'video' });
    const uri = res.assets?.[0]?.uri;
    if (!uri) return;
    setVideoBusy(true);
    try {
      setVideoResult(
        await NosmaiModeration.analyzeVideo(pathFromUri(uri), 500)
      );
    } finally {
      setVideoBusy(false);
    }
  };

  const toggleLive = async () => {
    if (liveOn) {
      setLiveOn(false);
      return;
    }
    if (Platform.OS === 'android') {
      const granted = await PermissionsAndroid.request(
        PermissionsAndroid.PERMISSIONS.CAMERA
      );
      if (granted !== PermissionsAndroid.RESULTS.GRANTED) return;
    }
    setLiveResult(null);
    setLiveOn(true);
  };

  return (
    <ScrollView contentContainerStyle={styles.container}>
      <Text style={styles.title}>Nosmai Moderation</Text>
      <Text style={styles.status}>{status}</Text>

      {/* TEXT */}
      <Text style={styles.section}>Text</Text>
      <TextInput
        style={styles.input}
        placeholder="Type a message to check"
        value={message}
        onChangeText={setMessage}
      />
      <Button
        title="Moderate Text"
        onPress={moderateText}
        disabled={!ready || textBusy}
      />
      {textBusy && <ActivityIndicator style={styles.spacer} />}
      {textResult && !textBusy && (
        <View
          style={[styles.card, textResult.blocked ? styles.block : styles.safe]}
        >
          <Text style={styles.verdict}>
            {textResult.blocked ? 'BLOCKED' : 'ALLOWED'}
          </Text>
          <Text>
            Category: {textResult.category} | Layer: {textResult.layer}
          </Text>
          <Text>Score: {textResult.score.toFixed(3)}</Text>
        </View>
      )}

      {/* IMAGE */}
      <Text style={styles.section}>Image</Text>
      <Button
        title="Pick Image"
        onPress={pickImage}
        disabled={!ready || imageBusy}
      />
      {imageUri && <Image source={{ uri: imageUri }} style={styles.preview} />}
      {imageBusy && <ActivityIndicator style={styles.spacer} />}
      {imageResult && !imageBusy && (
        <View
          style={[
            styles.card,
            imageResult.isUnsafe ? styles.block : styles.safe,
          ]}
        >
          <Text style={styles.verdict}>
            {imageResult.isUnsafe ? 'UNSAFE' : 'SAFE'}
          </Text>
          <Text>
            NSFW: {imageResult.nsfw} (explicit{' '}
            {(imageResult.nsfwScores.explicit * 100).toFixed(0)}%, sexy{' '}
            {(imageResult.nsfwScores.sexy * 100).toFixed(0)}%)
          </Text>
        </View>
      )}

      {/* VIDEO */}
      <Text style={styles.section}>Video</Text>
      <Button
        title="Pick Video"
        onPress={pickVideo}
        disabled={!ready || videoBusy}
      />
      {videoBusy && <ActivityIndicator style={styles.spacer} />}
      {videoResult && !videoBusy && (
        <View
          style={[
            styles.card,
            videoResult.isUnsafe ? styles.block : styles.safe,
          ]}
        >
          <Text style={styles.verdict}>
            {videoResult.isUnsafe ? 'UNSAFE' : 'SAFE'}
          </Text>
          <Text>Frames analyzed: {videoResult.framesAnalyzed}</Text>
          <Text>NSFW: {videoResult.nsfw}</Text>
        </View>
      )}

      {/* LIVE CAMERA */}
      <Text style={styles.section}>Live camera</Text>
      <Button
        title={liveOn ? 'Stop' : 'Start camera'}
        onPress={toggleLive}
        disabled={!ready}
      />
      {liveOn && (
        <>
          <NosmaiCameraPreview
            style={styles.livePreview}
            facing="back"
            onResult={setLiveResult}
          />
          {liveResult && (
            <View
              style={[
                styles.card,
                liveResult.isUnsafe ? styles.block : styles.safe,
              ]}
            >
              <Text style={styles.verdict}>
                {liveResult.isUnsafe ? 'UNSAFE' : 'SAFE'}
              </Text>
              <Text>NSFW: {liveResult.nsfw}</Text>
            </View>
          )}
        </>
      )}
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  container: { padding: 24, paddingTop: 60 },
  title: { fontSize: 22, fontWeight: '700' },
  status: { color: '#666', marginBottom: 8 },
  section: { fontSize: 16, fontWeight: '700', marginTop: 24, marginBottom: 8 },
  input: {
    borderWidth: 1,
    borderColor: '#ccc',
    borderRadius: 8,
    padding: 12,
    marginBottom: 12,
    fontSize: 15,
  },
  preview: {
    width: '100%',
    height: 220,
    borderRadius: 8,
    marginTop: 12,
    resizeMode: 'cover',
  },
  livePreview: {
    width: '100%',
    height: 320,
    borderRadius: 8,
    marginTop: 12,
    backgroundColor: '#000',
  },
  spacer: { marginTop: 16 },
  card: { marginTop: 16, padding: 16, borderRadius: 10 },
  safe: { backgroundColor: '#e8f5e9' },
  block: { backgroundColor: '#ffebee' },
  verdict: { fontSize: 18, fontWeight: '700', marginBottom: 6 },
});
