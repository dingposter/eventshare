import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { LocalStorageService } from '../services/LocalStorageService';
import { GlobalState } from '../common/GlobalState';
import { UserModel } from '../models/UserModel';
import { UUIDUtil } from '../utils/UUIDUtil';

@Entry
@Component
struct RegisterPage {
  @State username: string = '';
  @State password: string = '';
  @State confirmPassword: string = '';
  @State nickname: string = '';
  @State isLoading: boolean = false;
  
  async handleRegister(): Promise<void> {
    // 表单校验
    if (!this.username) {
      promptAction.showToast({ message: '请输入账号' });
      return;
    }
    if (!this.password) {
      promptAction.showToast({ message: '请输入密码' });
      return;
    }
    if (this.password !== this.confirmPassword) {
      promptAction.showToast({ message: '两次密码不一致' });
      return;
    }
    if (!this.nickname) {
      promptAction.showToast({ message: '请输入昵称' });
      return;
    }
    
    this.isLoading = true;
    try {
      const storage = await LocalStorageService.getInstance();
      const users = await storage.getAllUsers();
      
      // 检查账号是否已存在
      const existUser = users.find((u: UserModel) => u.username === this.username);
      if (existUser) {
        promptAction.showToast({ message: '该账号已被注册' });
        this.isLoading = false;
        return;
      }
      
      // 创建新用户
      const newUser: UserModel = {
        id: UUIDUtil.generate(),
        username: this.username,
        password: this.password,
        nickname: this.nickname,
        avatar: 'default',
        isTemp: false
      };
      
      users.push(newUser);
      await storage.saveAllUsers(users);
      await storage.saveCurrentUser(newUser);
      GlobalState.getInstance().currentUser = newUser;
      
      promptAction.showToast({ message: '注册成功' });
      router.replaceUrl({ url: 'pages/CalendarPage' });
    } catch (error) {
      promptAction.showToast({ message: '注册失败，请重试' });
    } finally {
      this.isLoading = false;
    }
  }
  
  build() {
    Column() {
      // 返回按钮
      Row() {
        Button('< 返回')
          .backgroundColor(Color.Transparent)
          .fontColor('#007DFF')
          .fontSize(16)
          .onClick(() => {
            router.back();
          })
      }
      .width('90%')
      .margin({ top: 20 })
      
      // 标题
      Text('注册账号')
        .fontSize(28)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 40, bottom: 40 })
      
      // 账号输入
      TextInput({ placeholder: '请输入账号（必填）' })
        .width('80%')
        .height(50)
        .fontSize(16)
        .margin({ bottom: 20 })
        .onChange((value: string) => {
          this.username = value;
        })
      
      // 密码输入
      TextInput({ placeholder: '请输入密码（必填）' })
        .width('80%')
        .height(50)
        .fontSize(16)
        .type(InputType.Password)
        .margin({ bottom: 20 })
        .onChange((value: string) => {
          this.password = value;
        })
      
      // 确认密码
      TextInput({ placeholder: '请确认密码（必填）' })
        .width('80%')
        .height(50)
        .fontSize(16)
        .type(InputType.Password)
        .margin({ bottom: 20 })
        .onChange((value: string) => {
          this.confirmPassword = value;
        })
      
      // 昵称输入
      TextInput({ placeholder: '请输入昵称（必填）' })
        .width('80%')
        .height(50)
        .fontSize(16)
        .margin({ bottom: 40 })
        .onChange((value: string) => {
          this.nickname = value;
        })
      
      // 注册按钮
      Button(this.isLoading ? '注册中...' : '注册')
        .width('80%')
        .height(50)
        .fontSize(18)
        .fontWeight(FontWeight.Medium)
        .backgroundColor('#007DFF')
        .enabled(!this.isLoading)
        .onClick(() => {
          this.handleRegister();
        })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
  }
}
