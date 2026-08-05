import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { LocalStorageService } from '../services/LocalStorageService';
import { GlobalState } from '../common/GlobalState';
import { UserModel, FriendRelationModel, FriendStatus } from '../models/UserModel';
import { UUIDUtil } from '../utils/UUIDUtil';

// 好友申请项接口
interface PendingRequestItem {
  relation: FriendRelationModel;
  user: UserModel;
}

@Entry
@Component
struct FriendPage {
  @State currentTab: 'list' | 'request' = 'list';
  @State currentUser: UserModel | null = null;
  @State friends: UserModel[] = [];
  @State pendingRequests: PendingRequestItem[] = [];
  @State searchKeyword: string = '';
  @State searchResults: UserModel[] = [];
  @State isSearching: boolean = false;
  
  async aboutToAppear(): Promise<void> {
    const storage = await LocalStorageService.getInstance();
    this.currentUser = await storage.getCurrentUser();
    
    if (!this.currentUser) {
      router.replaceUrl({ url: 'pages/LoginPage' });
      return;
    }
    
    await this.loadData();
  }
  
  async loadData(): Promise<void> {
    const storage = await LocalStorageService.getInstance();
    const relations = await storage.getFriendRelations();
    const users = await storage.getAllUsers();
    
    // 获取好友列表
    const friendIds = relations
      .filter(r => r.status === FriendStatus.AGREE && 
        (r.userId === this.currentUser?.id || r.friendId === this.currentUser?.id))
      .map(r => r.userId === this.currentUser?.id ? r.friendId : r.userId);
    
    this.friends = users.filter(u => friendIds.includes(u.id));
    
    // 获取待处理申请
    const pendingList: PendingRequestItem[] = [];
    relations
      .filter(r => r.status === FriendStatus.PENDING && r.friendId === this.currentUser?.id)
      .forEach(r => {
        const user = users.find(u => u.id === r.userId);
        if (user) {
          pendingList.push({ relation: r, user: user });
        }
      });
    this.pendingRequests = pendingList;
  }
  
  async handleSearch(): Promise<void> {
    if (!this.searchKeyword.trim()) {
      promptAction.showToast({ message: '请输入搜索关键词' });
      return;
    }
    
    this.isSearching = true;
    try {
      const storage = await LocalStorageService.getInstance();
      const users = await storage.getAllUsers();
      
      this.searchResults = users.filter(u => 
        u.id !== this.currentUser?.id &&
        (u.username.includes(this.searchKeyword) || u.nickname.includes(this.searchKeyword))
      );
    } catch (error) {
      promptAction.showToast({ message: '搜索失败' });
    } finally {
      this.isSearching = false;
    }
  }
  
  async handleSendRequest(targetUser: UserModel): Promise<void> {
    const storage = await LocalStorageService.getInstance();
    const relations = await storage.getFriendRelations();
    
    // 检查是否已发送申请或已是好友
    const existRelation = relations.find(r => 
      (r.userId === this.currentUser?.id && r.friendId === targetUser.id) ||
      (r.userId === targetUser.id && r.friendId === this.currentUser?.id)
    );
    
    if (existRelation) {
      if (existRelation.status === FriendStatus.AGREE) {
        promptAction.showToast({ message: '你们已经是好友了' });
      } else if (existRelation.status === FriendStatus.PENDING) {
        promptAction.showToast({ message: '已发送好友申请' });
      } else {
        promptAction.showToast({ message: '对方已拒绝你的申请' });
      }
      return;
    }
    
    // 发送好友申请
    const newRelation: FriendRelationModel = {
      id: UUIDUtil.generate(),
      userId: this.currentUser!.id,
      friendId: targetUser.id,
      status: FriendStatus.PENDING,
      createTime: Date.now()
    };
    
    relations.push(newRelation);
    await storage.saveFriendRelations(relations);
    
    promptAction.showToast({ message: '好友申请已发送' });
    this.searchKeyword = '';
    this.searchResults = [];
  }
  
  async handleAcceptRequest(relation: FriendRelationModel): Promise<void> {
    const storage = await LocalStorageService.getInstance();
    const relations = await storage.getFriendRelations();
    
    const index = relations.findIndex(r => r.id === relation.id);
    if (index > -1) {
      relations[index].status = FriendStatus.AGREE;
      await storage.saveFriendRelations(relations);
      await this.loadData();
      promptAction.showToast({ message: '已同意好友申请' });
    }
  }
  
  async handleRejectRequest(relation: FriendRelationModel): Promise<void> {
    const storage = await LocalStorageService.getInstance();
    const relations = await storage.getFriendRelations();
    
    const index = relations.findIndex(r => r.id === relation.id);
    if (index > -1) {
      relations[index].status = FriendStatus.REFUSE;
      await storage.saveFriendRelations(relations);
      await this.loadData();
      promptAction.showToast({ message: '已拒绝好友申请' });
    }
  }
  
  async handleRemoveFriend(friend: UserModel): Promise<void> {
    promptAction.showDialog({
      title: '解除好友',
      message: `确定要解除与 ${friend.nickname} 的好友关系吗？`,
      buttons: [
        { text: '取消', color: '#666666' },
        { text: '确定', color: '#FF0000' }
      ]
    }).then(async (result) => {
      if (result.index === 1) {
        const storage = await LocalStorageService.getInstance();
        const relations = await storage.getFriendRelations();
        
        const filtered = relations.filter(r => 
          !((r.userId === this.currentUser?.id && r.friendId === friend.id) ||
            (r.userId === friend.id && r.friendId === this.currentUser?.id))
        );
        
        await storage.saveFriendRelations(filtered);
        await this.loadData();
        promptAction.showToast({ message: '已解除好友关系' });
      }
    });
  }
  
  build() {
    Column() {
      // 标题栏
      Row() {
        Text('好友')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
      }
      .width('100%')
      .height(56)
      .justifyContent(FlexAlign.Center)
      .backgroundColor('#FFFFFF')
      
      // Tab切换
      Row() {
        Button('好友列表')
          .width('45%')
          .height(40)
          .backgroundColor(this.currentTab === 'list' ? '#007DFF' : '#E8E8E8')
          .fontColor(this.currentTab === 'list' ? '#FFFFFF' : '#333333')
          .onClick(() => {
            this.currentTab = 'list';
          })
        
        Button(`好友申请 (${this.pendingRequests.length})`)
          .width('45%')
          .height(40)
          .backgroundColor(this.currentTab === 'request' ? '#007DFF' : '#E8E8E8')
          .fontColor(this.currentTab === 'request' ? '#FFFFFF' : '#333333')
          .onClick(() => {
            this.currentTab = 'request';
          })
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .margin({ top: 10, bottom: 10 })
      
      if (this.currentTab === 'list') {
        this.FriendListTab()
      } else {
        this.RequestTab()
      }
      
      // 底部导航
      this.BottomNavigation()
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
  }
  
  @Builder
  FriendListTab() {
    Column() {
      // 搜索框
      Row() {
        TextInput({ placeholder: '搜索用户账号或昵称', text: this.searchKeyword })
          .layoutWeight(1)
          .height(40)
          .onChange((value: string) => {
            this.searchKeyword = value;
          })
        
        Button(this.isSearching ? '搜索中' : '搜索')
          .width(70)
          .height(40)
          .backgroundColor('#007DFF')
          .enabled(!this.isSearching)
          .onClick(() => {
            this.handleSearch();
          })
      }
      .width('95%')
      .margin({ bottom: 10 })
      
      // 搜索结果
      if (this.searchResults.length > 0) {
        Column() {
          Text('搜索结果')
            .fontSize(14)
            .fontColor('#666666')
            .width('95%')
            .margin({ bottom: 5 })
          
          List() {
            ForEach(this.searchResults, (user: UserModel) => {
              ListItem() {
                Row() {
                  Column() {
                    Text(user.nickname.charAt(0))
                      .fontSize(20)
                      .fontColor('#FFFFFF')
                  }
                  .width(40)
                  .height(40)
                  .borderRadius(20)
                  .backgroundColor('#007DFF')
                  .justifyContent(FlexAlign.Center)
                  
                  Column() {
                    Text(user.nickname)
                      .fontSize(16)
                      .fontWeight(FontWeight.Bold)
                    if (user.username) {
                      Text(`账号: ${user.username}`)
                        .fontSize(12)
                        .fontColor('#666666')
                    }
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)
                  .margin({ left: 10 })
                  
                  Button('添加')
                    .width(60)
                    .height(32)
                    .fontSize(14)
                    .backgroundColor('#4CAF50')
                    .onClick(() => {
                      this.handleSendRequest(user);
                    })
                }
                .width('100%')
                .padding(10)
                .backgroundColor('#FFFFFF')
                .borderRadius(8)
                .margin({ bottom: 8 })
              }
            })
          }
          .width('95%')
          .height(200)
        }
        .width('100%')
        .margin({ bottom: 10 })
      }
      
      // 好友列表
      if (this.friends.length > 0) {
        List() {
          ForEach(this.friends, (friend: UserModel) => {
            ListItem() {
              Row() {
                Column() {
                  Text(friend.nickname.charAt(0))
                    .fontSize(20)
                    .fontColor('#FFFFFF')
                }
                .width(40)
                .height(40)
                .borderRadius(20)
                .backgroundColor('#007DFF')
                .justifyContent(FlexAlign.Center)
                
                Column() {
                  Text(friend.nickname)
                    .fontSize(16)
                    .fontWeight(FontWeight.Bold)
                  if (friend.username) {
                    Text(`账号: ${friend.username}`)
                      .fontSize(12)
                      .fontColor('#666666')
                  }
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
                .margin({ left: 10 })
                
                Row() {
                  Button('私聊')
                    .width(50)
                    .height(32)
                    .fontSize(14)
                    .backgroundColor('#007DFF')
                    .onClick(() => {
                      router.pushUrl({
                        url: 'pages/PrivateChatPage',
                        params: { friendId: friend.id }
                      });
                    })
                  
                  Button('解除')
                    .width(50)
                    .height(32)
                    .fontSize(14)
                    .backgroundColor('#FF4444')
                    .margin({ left: 5 })
                    .onClick(() => {
                      this.handleRemoveFriend(friend);
                    })
                }
              }
              .width('100%')
              .padding(10)
              .backgroundColor('#FFFFFF')
              .borderRadius(8)
              .margin({ bottom: 8 })
            }
          })
        }
        .width('95%')
        .layoutWeight(1)
      } else {
        Column() {
          Text('暂无好友')
            .fontSize(16)
            .fontColor('#999999')
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      }
    }
    .width('100%')
    .layoutWeight(1)
    .padding(10)
  }
  
  @Builder
  RequestTab() {
    Column() {
      if (this.pendingRequests.length > 0) {
        List() {
          ForEach(this.pendingRequests, (item: PendingRequestItem) => {
            ListItem() {
              Row() {
                Column() {
                  Text(item.user.nickname.charAt(0))
                    .fontSize(20)
                    .fontColor('#FFFFFF')
                }
                .width(40)
                .height(40)
                .borderRadius(20)
                .backgroundColor('#007DFF')
                .justifyContent(FlexAlign.Center)
                
                Column() {
                  Text(item.user.nickname)
                    .fontSize(16)
                    .fontWeight(FontWeight.Bold)
                  Text('请求添加你为好友')
                    .fontSize(12)
                    .fontColor('#666666')
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
                .margin({ left: 10 })
                
                Row() {
                  Button('同意')
                    .width(50)
                    .height(32)
                    .fontSize(14)
                    .backgroundColor('#4CAF50')
                    .onClick(() => {
                      this.handleAcceptRequest(item.relation);
                    })
                  
                  Button('拒绝')
                    .width(50)
                    .height(32)
                    .fontSize(14)
                    .backgroundColor('#FF4444')
                    .margin({ left: 5 })
                    .onClick(() => {
                      this.handleRejectRequest(item.relation);
                    })
                }
              }
              .width('100%')
              .padding(10)
              .backgroundColor('#FFFFFF')
              .borderRadius(8)
              .margin({ bottom: 8 })
            }
          })
        }
        .width('95%')
        .layoutWeight(1)
      } else {
        Column() {
          Text('暂无好友申请')
            .fontSize(16)
            .fontColor('#999999')
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      }
    }
    .width('100%')
    .layoutWeight(1)
    .padding(10)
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
          .fontColor('#007DFF')
      }
      .layoutWeight(1)
      
      Column() {
        Text('👤')
          .fontSize(24)
        Text('我的')
          .fontSize(12)
          .fontColor('#666666')
      }
      .layoutWeight(1)
      .onClick(() => {
        router.replaceUrl({ url: 'pages/ProfilePage' });
      })
    }
    .width('100%')
    .height(60)
    .backgroundColor('#FFFFFF')
    .border({ width: { top: 1 }, color: '#E8E8E8' })
  }
}
