import UIAbility from '@ohos.app.ability.UIAbility';
import AbilityConstant from '@ohos.app.ability.AbilityConstant';
import Want from '@ohos.app.ability.Want';
import window from '@ohos.window';
import { LocalStorageService } from '../services/LocalStorageService';
import { GlobalState } from '../common/GlobalState';

export default class EntryAbility extends UIAbility {
  async onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): Promise<void> {
    // 设置全局context
    LocalStorageService.setContext(this.context);
    
    // 应用启动时检查登录状态
    try {
      const storage = await LocalStorageService.getInstance();
      const currentUser = await storage.getCurrentUser();
      
      if (currentUser) {
        GlobalState.getInstance().currentUser = currentUser;
      }
    } catch (error) {
      console.error('EntryAbility onCreate error:', error);
    }
  }

  async onWindowStageCreate(windowStage: window.WindowStage): Promise<void> {
    let targetPage = 'pages/LoginPage';
    
    try {
      const storage = await LocalStorageService.getInstance();
      const currentUser = await storage.getCurrentUser();
      
      if (currentUser) {
        targetPage = 'pages/CalendarPage';
      }
    } catch (error) {
      console.error('Check login status error:', error);
    }

    windowStage.loadContent(targetPage, (err) => {
      if (err.code) {
        console.error('Failed to load content. Cause:', err);
        return;
      }
      console.info('Succeeded in loading content.');
    });
  }

  onWindowStageDestroy(): void {
    console.info('onWindowStageDestroy');
  }

  onForeground(): void {
    console.info('onForeground');
  }

  onBackground(): void {
    console.info('onBackground');
  }
}
