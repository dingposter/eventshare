import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { LocalStorageService } from '../services/LocalStorageService';
import { GlobalState } from '../common/GlobalState';
import { GroupMessageModel, ActivityModel, VisibleType, FriendStatus } from '../models/UserModel';
import { UserModel } from '../models/UserModel';
import { MessageDataSource } from '../common/MessageDataSource';
import { UUIDUtil } from '../utils/UUIDUtil';

@Entry
@Component
struct GroupChatPage {
  @State activityId: string = '';
  @State activity: ActivityModel | null = null;
  @State currentUser: UserModel | null = null;
  private messages: MessageDataSource<GroupMessageModel> = new MessageDataSource<GroupMessageModel>();
  @State inputMessage: string = '';
  @State isLoading: boolean = false;
  @State friendIds: string[] = [];
  @State participants: UserModel[] = [];
  
  async aboutToAppear(): Promise<void> {
    const storage = await LocalStorageService.getInstance();
    this.currentUser = await storage.getCurrentUser();
    
    if (!this.currentUser) {
      router.replaceUrl({ url: 'pages/LoginPage' });
      return;
    }
    
    const params = router.getParams() as Record<string, Object>;
    if (params) {
      this.activityId = (params['activityId'] as string) || '';
      if (this.activityId) {
        await this.loadActivity();
        await this.loadMessages();
      }
    }
  }
  
  async loadActivity(): Promise<void> {
    const storage = await LocalStorageService.getInstance();
    const activities = await storage.getActivities();
    this.activity = activities.find(a => a.id === this.activityId) || null;
    
    if (!this.activity) {
      promptAction.showToast({ message: '活动不存在' });
      router.back();
      return;
    }
    
    // 验证权限
    const hasPermission = this.canViewActivity(this.activity);
    if (!hasPermission) {
      promptAction.showToast({ message: '你没有权限查看此活动' });
      router.back();
      return;
    }
    
    // 获取好友列表
    const relations = await storage.getFriendRelations();
    this.friendIds = relations
      .filter(r => r.status === FriendStatus.AGREE && 
        (r.userId === this.currentUser?.id || r.friendId === this.currentUser?.id))
      .map(r => r.userId === this.currentUser?.id ? r.friendId : r.userId);
    
    // 获取参与者列表
    const users = await storage.getAllUsers();
    if (this.activity.visibleType === VisibleType.SELF) {
      this.participants = users.filter(u => u.id === this.activity?.publisherId);
    } else if (this.activity.visibleType === VisibleType.ASSIGN_FRIEND) {
      this.participants = users.filter(u => 
        u.id === this.activity?.publisherId || 
        this.activity?.visibleFriendIds.includes(u.id)
      );
    } else {
      this.participants = users.filter(u => 
        u.id === this.activity?.publisherId || 
        this.friendIds.includes(u.id)
      );
    }
  }
  
  canViewActivity(activity: ActivityModel): boolean {
    if (!this.currentUser) return false;
    
    if (activity.publisherId === this.currentUser.id) return true;
    
    switch (activity.visibleType) {
      case VisibleType.SELF:
        return false;
      case VisibleType.ASSIGN_FRIEND:
        return activity.visibleFriendIds.includes(this.currentUser.id);
      case VisibleType.ALL_FRIEND:
        return this.friendIds.includes(activity.publisherId);
      default:
        return false;
    }
  }
  
  async loadMessages(): Promise<void> {
    const storage = await LocalStorageService.getInstance();
    const allMessages = await storage.getGroupMessages();
    
    const messages: GroupMessageModel[] = allMessages
      .filter(m => m.activityId === this.activityId)
      .sort((a, b) => a.sendTime - b.sendTime);
    this.messages.reload(messages);
  }
  
  async handleSend(): Promise<void> {
    if (!this.inputMessage.trim()) {
      return;
    }
    
    this.isLoading = true;
    try {
      const storage = await LocalStorageService.getInstance();
      const allMessages = await storage.getGroupMessages();
      
      const newMessage: GroupMessageModel = {
        id: UUIDUtil.generate(),
        activityId: this.activityId,
        userId: this.currentUser!.id,
        content: this.inputMessage,
        sendTime: Date.now()
      };
      
      allMessages.push(newMessage);
      await storage.saveGroupMessages(allMessages);
      
      this.messages.append(newMessage);
      this.inputMessage = '';
    } catch (error) {
      promptAction.showToast({ message: '发送失败' });
    } finally {
      this.isLoading = false;
    }
  }
  
  getSenderName(userId: string): string {
    const user = this.participants.find(u => u.id === userId);
    return user?.nickname || '未知用户';
  }
  
  formatTime(timestamp: number): string {
    const date = new Date(timestamp);
    const hours = date.getHours().toString().padStart(2, '0');
    const minutes = date.getMinutes().toString().padStart(2, '0');
    return `${hours}:${minutes}`;
  }
  
  build() {
    Column() {
      // 标题栏
      Row() {
        Button('< 返回')
          .backgroundColor(Color.Transparent)
          .fontColor('#007DFF')
          .onClick(() => {
            router.back();
          })
        
        Column() {
          Text(this.activity?.title || '群聊')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
          Text(`${this.participants.length}人`)
            .fontSize(12)
            .fontColor('#666666')
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Center)
        
        Text('')
          .width(60)
      }
      .width('100%')
      .height(56)
      .padding({ left: 15, right: 15 })
      .backgroundColor('#FFFFFF')
      
      // 消息列表
      List() {
        LazyForEach(this.messages, (message: GroupMessageModel) => {
          ListItem() {
            if (message.userId === this.currentUser?.id) {
              // 自己的消息（右侧）
              Row() {
                Column() {
                  Text(message.content)
                    .fontSize(14)
                    .fontColor('#FFFFFF')
                    .padding(10)
                    .backgroundColor('#007DFF')
                    .borderRadius({ topLeft: 12, topRight: 12, bottomLeft: 12, bottomRight: 4 })
                  
                  Text(this.formatTime(message.sendTime))
                    .fontSize(10)
                    .fontColor('#999999')
                    .margin({ top: 4 })
                }
                .alignItems(HorizontalAlign.End)
              }
              .width('100%')
              .justifyContent(FlexAlign.End)
              .padding({ right: 15 })
            } else {
              // 他人的消息（左侧）
              Row() {
                Column() {
                  Text(this.getSenderName(message.userId))
                    .fontSize(12)
                    .fontColor('#666666')
                    .margin({ bottom: 4 })
                  
                  Text(message.content)
                    .fontSize(14)
                    .fontColor('#333333')
                    .padding(10)
                    .backgroundColor('#FFFFFF')
                    .borderRadius({ topLeft: 12, topRight: 12, bottomLeft: 4, bottomRight: 12 })
                  
                  Text(this.formatTime(message.sendTime))
                    .fontSize(10)
                    .fontColor('#999999')
                    .margin({ top: 4 })
                }
                .alignItems(HorizontalAlign.Start)
              }
              .width('100%')
              .justifyContent(FlexAlign.Start)
              .padding({ left: 15 })
            }
          }
          .width('100%')
          .margin({ bottom: 15 })
        }, (message: GroupMessageModel): string => message.id)
      }
      .width('100%')
      .layoutWeight(1)
      .padding({ top: 10, bottom: 10 })
      .backgroundColor('#F5F5F5')
      
      // 输入框
      Row() {
        TextInput({ placeholder: '输入消息', text: this.inputMessage })
          .layoutWeight(1)
          .height(40)
          .backgroundColor('#FFFFFF')
          .borderRadius(20)
          .onChange((value: string) => {
            this.inputMessage = value;
          })
        
        Button(this.isLoading ? '发送中' : '发送')
          .width(70)
          .height(40)
          .backgroundColor('#007DFF')
          .enabled(!this.isLoading && this.inputMessage.trim().length > 0)
          .margin({ left: 10 })
          .onClick(() => {
            this.handleSend();
          })
      }
      .width('100%')
      .padding({ left: 15, right: 15, top: 10, bottom: 10 })
      .backgroundColor('#FFFFFF')
    }
    .width('100%')
    .height('100%')
  }
}
