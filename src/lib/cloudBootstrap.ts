import { useNutriStore } from '../store/useNutriStore';
import { fetchCloudSnapshot } from './cloudSync';

export async function loadCloudIntoStore(userId: string): Promise<void> {
  const snap = await fetchCloudSnapshot(userId);
  useNutriStore.setState({
    days: snap.days,
    weights: snap.weights,
    settings: snap.settings,
    customFoods: snap.customFoods,
    remoteUserId: userId,
  });
}
