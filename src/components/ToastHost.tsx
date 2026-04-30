import { useNutriStore } from '../store/useNutriStore';

export function ToastHost() {
  const message = useNutriStore((s) => s.toastMessage);
  return <div className={'toast' + (message ? ' show' : '')}>{message ?? ''}</div>;
}
