import ReactDOM from 'react-dom/client';
import './index.css';
import StartScreen from './screens/StartScreen';
import { BaseProvider } from './contexts/BaseContext';

ReactDOM.createRoot(document.getElementById('root') as HTMLElement)
  .render(
    <BaseProvider>
      <StartScreen />
    </BaseProvider>
  );
