import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { LocalStorageService } from '../services/LocalStorageService';
import { GlobalState } from '../common/GlobalState';
import { UserModel } from '../models/UserModel';

@Entry
@Component
struct ProfilePage {
  @State currentUser: UserModel | null = null;
  @State isEditing: boolean = false;
  @State editUsername: string = '';
  @State editPassword: string = '';
  @State editNickname: string = '';
  @State isLoading: boolean = false;
  
  async aboutToAppear(): Promise<void> {
    const storage = await LocalStorageService.getInstance();
    this.currentUser = await storage.getCurrentUser();
    
    if (this.currentUser) {
      this.editUsername = this.currentUser.username;
      this.editPassword = this.currentUser.password;
      this.editNickname = this.currentUser.nickname;
    }
  }
  
  async handleSaveProfile(): Promise<void> {
    if (!this.currentUser) return;
    
    if (!this.editNickname) {
      promptAction.showToast({ message: '昵称不能为空' });
      return;
    }
    
    // 临时用户转正式用户
    if (this.currentUser.isTemp) {
      if (!this.editUsername) {
        promptAction.showToast({ message: '请填写账号以转为正式用户' });
        return;
      }
      if (!this.editPassword) {
        promptAction.showToast({ message: '请填写密码以转为正式用户' });
        return;
      }
      
      this.isLoading = true;
      try {
        const storage = await LocalStorageService.getInstance();
        const users = await storage.getAllUsers();
        
        // 检查账号是否已存在
        const existUser = users.find((u: UserModel) => 
          u.username === this.editUsername && u.id !== this.currentUser!.id
        );
        if (existUser) {
          promptAction.showToast({ message: '该账号已被使用' });
          this.isLoading = false;
          return;
        }
        
        // 更新用户信息
        const updatedUser: UserModel = {
          id: this.currentUser!.id,
          username: this.editUsername,
          password: this.editPassword,
          nickname: this.editNickname,
          avatar: this.currentUser!.avatar,
          isTemp: false
        };
        
        const userIndex = users.findIndex((u: UserModel) => u.id === this.currentUser!.id);
        if (userIndex > -1) {
          users[userIndex] = updatedUser;
        }
        
        await storage.saveAllUsers(users);
        await storage.saveCurrentUser(updatedUser);
        GlobalState.getInstance().currentUser = updatedUser;
        this.currentUser = updatedUser;
        this.isEditing = false;
        
        promptAction.showToast({ message: '保存成功，已转为正式用户' });
      } catch (error) {
        promptAction.showToast({ message: '保存失败' });
      } finally {
        this.isLoading = false;
      }
    } else {
      // 正式用户修改信息
      this.isLoading = true;
      try {
        const storage = await LocalStorageService.getInstance();
        const users = await storage.getAllUsers();
        
        const updatedUser: UserModel = {
          id: this.currentUser!.id,
          username: this.currentUser!.username,
          password: this.currentUser!.password,
          nickname: this.editNickname,
          avatar: this.currentUser!.avatar,
          isTemp: this.currentUser!.isTemp
        };
        
        const userIndex = users.findIndex((u: UserModel) => u.id === this.currentUser!.id);
        if (userIndex > -1) {
          users[userIndex] = updatedUser;
        }
        
        await storage.saveAllUsers(users);
        await storage.saveCurrentUser(updatedUser);
        GlobalState.getInstance().currentUser = updatedUser;
        this.currentUser = updatedUser;
        this.isEditing = false;
        
        promptAction.showToast({ message: '保存成功' });
      } catch (error) {
        promptAction.showToast({ message: '保存失败' });
      } finally {
        this.isLoading = false;
      }
    }
  }
  
  async handleLogout(): Promise<void> {
    promptAction.showDialog({
      title: '退出登录',
      message: '确定要退出登录吗？',
      buttons: [
        { text: '取消', color: '#666666' },
        { text: '确定', color: '#FF0000' }
      ]
    }).then(async (result) => {
      if (result.index === 1) {
        const storage = await LocalStorageService.getInstance();
        await storage.clearCurrentUser();
        GlobalState.getInstance().currentUser = null;
        router.replaceUrl({ url: 'pages/LoginPage' });
      }
    });
  }
  
  build() {
    Column() {
      // 标题栏
      Row() {
        Text('个人中心')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
      }
      .width('100%')
      .height(56)
      .justifyContent(FlexAlign.Center)
      .backgroundColor('#FFFFFF')
      
      if (this.currentUser) {
        Column() {
          // 头像
          Column() {
            Text(this.currentUser.nickname.charAt(0))
              .fontSize(48)
              .fontColor('#FFFFFF')
          }
          .width(80)
          .height(80)
          .borderRadius(40)
          .backgroundColor('#007DFF')
          .justifyContent(FlexAlign.Center)
          .margin({ top: 30, bottom: 20 })
          
          // 用户类型标识
          if (this.currentUser.isTemp) {
            Text('临时用户')
              .fontSize(14)
              .fontColor('#FF9800')
              .backgroundColor('#FFF3E0')
              .padding({ left: 8, right: 8, top: 4, bottom: 4 })
              .borderRadius(4)
              .margin({ bottom: 20 })
          } else {
            Text('正式用户')
              .fontSize(14)
              .fontColor('#4CAF50')
              .backgroundColor('#E8F5E9')
              .padding({ left: 8, right: 8, top: 4, bottom: 4 })
              .borderRadius(4)
              .margin({ bottom: 20 })
          }
          
          // 用户信息
          Column() {
            Row() {
              Text('用户ID：')
                .fontSize(16)
                .fontColor('#666666')
              Text(this.currentUser.id)
                .fontSize(14)
                .fontColor('#999999')
                .layoutWeight(1)
            }
            .width('100%')
            .margin({ bottom: 15 })
            
            if (this.isEditing) {
              // 编辑模式
              if (this.currentUser.isTemp) {
                TextInput({ placeholder: '请输入账号', text: this.editUsername })
                  .width('100%')
                  .height(40)
                  .margin({ bottom: 10 })
                  .onChange((value: string) => {
                    this.editUsername = value;
                  })
                
                TextInput({ placeholder: '请输入密码', text: this.editPassword })
                  .width('100%')
                  .height(40)
                  .type(InputType.Password)
                  .margin({ bottom: 10 })
                  .onChange((value: string) => {
                    this.editPassword = value;
                  })
              }
              
              TextInput({ placeholder: '请输入昵称', text: this.editNickname })
                .width('100%')
                .height(40)
                .margin({ bottom: 20 })
                .onChange((value: string) => {
                  this.editNickname = value;
                })
              
              Row() {
                Button('取消')
                  .width('45%')
                  .backgroundColor('#E8E8E8')
                  .fontColor('#333333')
                  .onClick(() => {
                    this.isEditing = false;
                    this.editUsername = this.currentUser?.username || '';
                    this.editPassword = this.currentUser?.password || '';
                    this.editNickname = this.currentUser?.nickname || '';
                  })
                
                Button(this.isLoading ? '保存中...' : '保存')
                  .width('45%')
                  .backgroundColor('#007DFF')
                  .enabled(!this.isLoading)
                  .onClick(() => {
                    this.handleSaveProfile();
                  })
              }
              .width('100%')
              .justifyContent(FlexAlign.SpaceBetween)
            } else {
              // 显示模式
              if (!this.currentUser.isTemp) {
                Row() {
                  Text('账号：')
                    .fontSize(16)
                    .fontColor('#666666')
                  Text(this.currentUser.username)
                    .fontSize(16)
                    .fontColor('#333333')
                }
                .width('100%')
                .margin({ bottom: 15 })
              }
              
              Row() {
                Text('昵称：')
                  .fontSize(16)
                  .fontColor('#666666')
                Text(this.currentUser.nickname)
                  .fontSize(16)
                  .fontColor('#333333')
              }
              .width('100%')
              .margin({ bottom: 20 })
              
              Button('编辑资料')
                .width('100%')
                .height(45)
                .backgroundColor('#007DFF')
                .onClick(() => {
                  this.isEditing = true;
                })
            }
          }
          .width('85%')
          .padding(20)
          .backgroundColor('#FFFFFF')
          .borderRadius(12)
          
          // 退出登录按钮
          Button('退出登录')
            .width('85%')
            .height(45)
            .backgroundColor('#FF4444')
            .margin({ top: 30 })
            .onClick(() => {
              this.handleLogout();
            })
        }
        .width('100%')
        .layoutWeight(1)
      }
      
      // 底部导航
      this.BottomNavigation()
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
  }
  
  @Builder
  BottomNavigation() {
    Row() {
      Column() {
        Text('📅')
          .fontSize(24)
        Text('日历')
          .fontSize(12)
          .fontColor('#666666')
      }
      .layoutWeight(1)
      .onClick(() => {
        router.replaceUrl({ url: 'pages/CalendarPage' });
      })
      
      Column() {
        Text('👥')
          .fontSize(24)
        Text('好友')
          .fontSize(12)
          .fontColor('#666666')
      }
      .layoutWeight(1)
      .onClick(() => {
        router.replaceUrl({ url: 'pages/FriendPage' });
      })
      
      Column() {
        Text('👤')
          .fontSize(24)
        Text('我的')
          .fontSize(12)
          .fontColor('#007DFF')
      }
      .layoutWeight(1)
    }
    .width('100%')
    .height(60)
    .backgroundColor('#FFFFFF')
    .border({ width: { top: 1 }, color: '#E8E8E8' })
  }
}
