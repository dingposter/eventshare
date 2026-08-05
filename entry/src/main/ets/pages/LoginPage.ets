import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { LocalStorageService } from '../services/LocalStorageService';
import { GlobalState } from '../common/GlobalState';
import { UserModel } from '../models/UserModel';
import { UUIDUtil } from '../utils/UUIDUtil';

@Entry
@Component
struct LoginPage {
  @State username: string = '';
  @State password: string = '';
  @State isLoading: boolean = false;
  
  async handleLogin(): Promise<void> {
    if (!this.username || !this.password) {
      promptAction.showToast({ message: '请输入账号和密码' });
      return;
    }
    
    this.isLoading = true;
    try {
      const storage = await LocalStorageService.getInstance();
      const users = await storage.getAllUsers();
      
      const user = users.find((u: UserModel) => 
        u.username === this.username && u.password === this.password
      );
      
      if (user) {
        await storage.saveCurrentUser(user);
        GlobalState.getInstance().currentUser = user;
        promptAction.showToast({ message: '登录成功' });
        router.replaceUrl({ url: 'pages/CalendarPage' });
      } else {
        promptAction.showToast({ message: '账号或密码错误' });
      }
    } catch (error) {
      console.error('Login error:', error);
      promptAction.showToast({ message: '登录失败，请重试' });
    } finally {
      this.isLoading = false;
    }
  }
  
  async handleSkipRegister(): Promise<void> {
    this.isLoading = true;
    try {
      console.info('handleSkipRegister start');
      const storage = await LocalStorageService.getInstance();
      console.info('LocalStorageService getInstance success');
      
      const users = await storage.getAllUsers();
      console.info('getAllUsers success, count:', users.length);
      
      // 创建临时用户
      const tempUser: UserModel = {
        id: UUIDUtil.generate(),
        username: '',
        password: '',
        nickname: '临时用户' + Date.now().toString().slice(-4),
        avatar: 'default',
        isTemp: true
      };
      console.info('tempUser created:', tempUser.nickname);
      
      users.push(tempUser);
      await storage.saveAllUsers(users);
      console.info('saveAllUsers success');
      
      await storage.saveCurrentUser(tempUser);
      console.info('saveCurrentUser success');
      
      GlobalState.getInstance().currentUser = tempUser;
      console.info('GlobalState updated');
      
      promptAction.showToast({ message: '已创建临时账号' });
      router.replaceUrl({ url: 'pages/CalendarPage' });
      console.info('router.replaceUrl called');
    } catch (error) {
      console.error('Skip register error:', error);
      promptAction.showToast({ message: '创建临时账号失败: ' + error });
    } finally {
      this.isLoading = false;
    }
  }
  
  build() {
    Column() {
      // 标题
      Text('日历活动管理')
        .fontSize(32)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 80, bottom: 60 })
      
      // 账号输入
      TextInput({ placeholder: '请输入账号' })
        .width('80%')
        .height(50)
        .fontSize(16)
        .margin({ bottom: 20 })
        .onChange((value: string) => {
          this.username = value;
        })
      
      // 密码输入
      TextInput({ placeholder: '请输入密码' })
        .width('80%')
        .height(50)
        .fontSize(16)
        .type(InputType.Password)
        .margin({ bottom: 40 })
        .onChange((value: string) => {
          this.password = value;
        })
      
      // 登录按钮
      Button(this.isLoading ? '登录中...' : '登录')
        .width('80%')
        .height(50)
        .fontSize(18)
        .fontWeight(FontWeight.Medium)
        .backgroundColor('#007DFF')
        .margin({ bottom: 15 })
        .enabled(!this.isLoading)
        .onClick(() => {
          this.handleLogin();
        })
      
      // 注册按钮
      Button('注册账号')
        .width('80%')
        .height(50)
        .fontSize(18)
        .fontWeight(FontWeight.Medium)
        .backgroundColor('#E8E8E8')
        .fontColor('#333333')
        .margin({ bottom: 15 })
        .onClick(() => {
          router.pushUrl({ url: 'pages/RegisterPage' });
        })
      
      // 跳过注册
      Button(this.isLoading ? '处理中...' : '跳过注册，直接体验')
        .width('80%')
        .height(50)
        .fontSize(16)
        .backgroundColor(Color.Transparent)
        .fontColor('#666666')
        .enabled(!this.isLoading)
        .onClick(() => {
          this.handleSkipRegister();
        })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
  }
}
