import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { LocalStorageService } from '../services/LocalStorageService';
import { GlobalState } from '../common/GlobalState';
import { PrivateMessageModel, FriendStatus } from '../models/UserModel';
import { UserModel } from '../models/UserModel';
import { MessageDataSource } from '../common/MessageDataSource';
import { UUIDUtil } from '../utils/UUIDUtil';

@Entry
@Component
struct PrivateChatPage {
  @State friendId: string = '';
  @State friend: UserModel | null = null;
  @State currentUser: UserModel | null = null;
  private messages: MessageDataSource<PrivateMessageModel> = new MessageDataSource<PrivateMessageModel>();
  @State inputMessage: string = '';
  @State isLoading: boolean = false;
  
  async aboutToAppear(): Promise<void> {
    const storage = await LocalStorageService.getInstance();
    this.currentUser = await storage.getCurrentUser();
    
    if (!this.currentUser) {
      router.replaceUrl({ url: 'pages/LoginPage' });
      return;
    }
    
    const params = router.getParams() as Record<string, Object>;
    if (params) {
      this.friendId = (params['friendId'] as string) || '';
      if (this.friendId) {
        await this.loadFriend();
        await this.loadMessages();
      }
    }
  }
  
  async loadFriend(): Promise<void> {
    const storage = await LocalStorageService.getInstance();
    const users = await storage.getAllUsers();
    this.friend = users.find(u => u.id === this.friendId) || null;
    
    // 验证好友关系
    const relations = await storage.getFriendRelations();
    const isFriend = relations.some(r => 
      r.status === FriendStatus.AGREE &&
      ((r.userId === this.currentUser?.id && r.friendId === this.friendId) ||
        (r.userId === this.friendId && r.friendId === this.currentUser?.id))
    );
    
    if (!isFriend) {
      promptAction.showToast({ message: '你们不是好友，无法聊天' });
      router.back();
    }
  }
  
  async loadMessages(): Promise<void> {
    const storage = await LocalStorageService.getInstance();
    const allMessages = await storage.getPrivateMessages();
    
    // 获取当前会话的消息
    const messages: PrivateMessageModel[] = allMessages
      .filter(m => 
        (m.fromUserId === this.currentUser?.id && m.toUserId === this.friendId) ||
        (m.fromUserId === this.friendId && m.toUserId === this.currentUser?.id)
      )
      .sort((a, b) => a.sendTime - b.sendTime);
    this.messages.reload(messages);
    
    // 标记消息为已读
    const unreadMessages = allMessages.filter(m => 
      m.fromUserId === this.friendId && 
      m.toUserId === this.currentUser?.id && 
      !m.isRead
    );
    
    if (unreadMessages.length > 0) {
      unreadMessages.forEach(m => m.isRead = true);
      await storage.savePrivateMessages(allMessages);
    }
  }
  
  async handleSend(): Promise<void> {
    if (!this.inputMessage.trim()) {
      return;
    }
    
    this.isLoading = true;
    try {
      const storage = await LocalStorageService.getInstance();
      const allMessages = await storage.getPrivateMessages();
      
      const newMessage: PrivateMessageModel = {
        id: UUIDUtil.generate(),
        fromUserId: this.currentUser!.id,
        toUserId: this.friendId,
        content: this.inputMessage,
        sendTime: Date.now(),
        isRead: false
      };
      
      allMessages.push(newMessage);
      await storage.savePrivateMessages(allMessages);
      
      this.messages.append(newMessage);
      this.inputMessage = '';
    } catch (error) {
      promptAction.showToast({ message: '发送失败' });
    } finally {
      this.isLoading = false;
    }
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
        
        Text(this.friend?.nickname || '私聊')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
        
        Text('')
          .width(60)
      }
      .width('100%')
      .height(56)
      .padding({ left: 15, right: 15 })
      .backgroundColor('#FFFFFF')
      
      // 消息列表
      List() {
        LazyForEach(this.messages, (message: PrivateMessageModel) => {
          ListItem() {
            if (message.fromUserId === this.currentUser?.id) {
              // 发送的消息（右侧）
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
              // 接收的消息（左侧）
              Row() {
                Column() {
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
        }, (message: PrivateMessageModel): string => message.id)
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
