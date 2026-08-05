import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { LocalStorageService } from '../services/LocalStorageService';
import { GlobalState } from '../common/GlobalState';
import { ActivityModel, VisibleType, FriendStatus } from '../models/UserModel';
import { UserModel } from '../models/UserModel';
import { UUIDUtil } from '../utils/UUIDUtil';

@Entry
@Component
struct ActivityDetailPage {
  @State mode: 'create' | 'view' | 'edit' = 'create';
  @State activityId: string = '';
  @State selectedDate: string = '';
  
  @State title: string = '';
  @State content: string = '';
  @State date: string = '';
  @State startTime: string = '09:00';
  @State endTime: string = '10:00';
  @State address: string = '';
  @State remark: string = '';
  @State visibleType: VisibleType = VisibleType.SELF;
  @State selectedFriendIds: string[] = [];
  
  @State currentUser: UserModel | null = null;
  @State friends: UserModel[] = [];
  @State isLoading: boolean = false;
  
  async aboutToAppear(): Promise<void> {
    const storage = await LocalStorageService.getInstance();
    this.currentUser = await storage.getCurrentUser();
    
    if (!this.currentUser) {
      router.replaceUrl({ url: 'pages/LoginPage' });
      return;
    }
    
    // 加载好友列表
    await this.loadFriends();
    
    // 获取路由参数
    const params = router.getParams() as Record<string, Object>;
    if (params) {
      this.mode = (params['mode'] as 'create' | 'view' | 'edit') || 'create';
      this.activityId = (params['activityId'] as string) || '';
      this.selectedDate = (params['date'] as string) || this.formatDate(new Date());
      
      if (this.mode === 'create') {
        this.date = this.selectedDate;
      } else if (this.activityId) {
        await this.loadActivity();
      }
    }
  }
  
  async loadFriends(): Promise<void> {
    const storage = await LocalStorageService.getInstance();
    const relations = await storage.getFriendRelations();
    const users = await storage.getAllUsers();
    
    const friendIds = relations
      .filter(r => r.status === FriendStatus.AGREE && 
        (r.userId === this.currentUser?.id || r.friendId === this.currentUser?.id))
      .map(r => r.userId === this.currentUser?.id ? r.friendId : r.userId);
    
    this.friends = users.filter(u => friendIds.includes(u.id));
  }
  
  async loadActivity(): Promise<void> {
    const storage = await LocalStorageService.getInstance();
    const activities = await storage.getActivities();
    const activity = activities.find(a => a.id === this.activityId);
    
    if (activity) {
      this.title = activity.title;
      this.content = activity.content;
      this.date = activity.date;
      this.startTime = activity.startTime;
      this.endTime = activity.endTime;
      this.address = activity.address;
      this.remark = activity.remark;
      this.visibleType = activity.visibleType;
      this.selectedFriendIds = [...activity.visibleFriendIds];
    }
  }
  
  formatDate(date: Date): string {
    const year = date.getFullYear();
    const month = (date.getMonth() + 1).toString().padStart(2, '0');
    const day = date.getDate().toString().padStart(2, '0');
    return `${year}-${month}-${day}`;
  }
  
  validateForm(): boolean {
    if (!this.title) {
      promptAction.showToast({ message: '请输入活动标题' });
      return false;
    }
    if (!this.content) {
      promptAction.showToast({ message: '请输入活动内容' });
      return false;
    }
    if (!this.date) {
      promptAction.showToast({ message: '请选择日期' });
      return false;
    }
    if (!this.startTime || !this.endTime) {
      promptAction.showToast({ message: '请选择起止时间' });
      return false;
    }
    if (this.startTime >= this.endTime) {
      promptAction.showToast({ message: '结束时间必须晚于开始时间' });
      return false;
    }
    if (!this.address) {
      promptAction.showToast({ message: '请输入活动地点' });
      return false;
    }
    if (this.visibleType === VisibleType.ASSIGN_FRIEND && this.selectedFriendIds.length === 0) {
      promptAction.showToast({ message: '请选择可见好友' });
      return false;
    }
    return true;
  }
  
  async handleSave(): Promise<void> {
    if (!this.validateForm()) return;
    
    this.isLoading = true;
    try {
      const storage = await LocalStorageService.getInstance();
      const activities = await storage.getActivities();
      
      if (this.mode === 'create') {
        const newActivity: ActivityModel = {
          id: UUIDUtil.generate(),
          publisherId: this.currentUser!.id,
          title: this.title,
          content: this.content,
          date: this.date,
          startTime: this.startTime,
          endTime: this.endTime,
          address: this.address,
          remark: this.remark,
          visibleType: this.visibleType,
          visibleFriendIds: this.selectedFriendIds,
          createTime: Date.now()
        };
        
        activities.push(newActivity);
        await storage.saveActivities(activities);
        promptAction.showToast({ message: '创建成功' });
      } else {
        const index = activities.findIndex(a => a.id === this.activityId);
        if (index > -1) {
          const oldActivity = activities[index];
          activities[index] = {
            id: oldActivity.id,
            publisherId: oldActivity.publisherId,
            title: this.title,
            content: this.content,
            date: this.date,
            startTime: this.startTime,
            endTime: this.endTime,
            address: this.address,
            remark: this.remark,
            visibleType: this.visibleType,
            visibleFriendIds: this.selectedFriendIds,
            createTime: oldActivity.createTime
          };
          
          await storage.saveActivities(activities);
          promptAction.showToast({ message: '保存成功' });
        }
      }
      
      router.back();
    } catch (error) {
      promptAction.showToast({ message: '保存失败' });
    } finally {
      this.isLoading = false;
    }
  }
  
  async handleDelete(): Promise<void> {
    promptAction.showDialog({
      title: '删除活动',
      message: '确定要删除这个活动吗？',
      buttons: [
        { text: '取消', color: '#666666' },
        { text: '删除', color: '#FF0000' }
      ]
    }).then(async (result) => {
      if (result.index === 1) {
        const storage = await LocalStorageService.getInstance();
        const activities = await storage.getActivities();
        const filtered = activities.filter(a => a.id !== this.activityId);
        await storage.saveActivities(filtered);
        
        promptAction.showToast({ message: '删除成功' });
        router.back();
      }
    });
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
        
        Text(this.mode === 'create' ? '创建活动' : this.mode === 'edit' ? '编辑活动' : '活动详情')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
        
        if (this.mode === 'view') {
          Button('编辑')
            .backgroundColor(Color.Transparent)
            .fontColor('#007DFF')
            .onClick(() => {
              this.mode = 'edit';
            })
        } else {
          Text('')
            .width(60)
        }
      }
      .width('100%')
      .height(56)
      .padding({ left: 15, right: 15 })
      .backgroundColor('#FFFFFF')
      
      Scroll() {
        Column() {
          // 表单内容
          Column() {
            // 标题
            Column() {
              Text('活动标题 *')
                .fontSize(14)
                .fontColor('#666666')
                .width('100%')
              TextInput({ placeholder: '请输入标题', text: this.title })
                .width('100%')
                .height(40)
                .enabled(this.mode !== 'view')
                .onChange((value: string) => {
                  this.title = value;
                })
            }
            .width('100%')
            .margin({ bottom: 15 })
            
            // 活动内容
            Column() {
              Text('活动内容 *')
                .fontSize(14)
                .fontColor('#666666')
                .width('100%')
              TextArea({ placeholder: '请输入活动内容', text: this.content })
                .width('100%')
                .height(80)
                .enabled(this.mode !== 'view')
                .onChange((value: string) => {
                  this.content = value;
                })
            }
            .width('100%')
            .margin({ bottom: 15 })
            
            // 日期
            Column() {
              Text('活动日期 *')
                .fontSize(14)
                .fontColor('#666666')
                .width('100%')
              TextInput({ text: this.date })
                .width('100%')
                .height(40)
                .enabled(this.mode !== 'view')
                .onChange((value: string) => {
                  this.date = value;
                })
            }
            .width('100%')
            .margin({ bottom: 15 })
            
            // 时间
            Row() {
              Column() {
                Text('开始时间 *')
                  .fontSize(14)
                  .fontColor('#666666')
                  .width('100%')
                TextInput({ text: this.startTime })
                  .width('100%')
                  .height(40)
                  .enabled(this.mode !== 'view')
                  .onChange((value: string) => {
                    this.startTime = value;
                  })
              }
              .layoutWeight(1)
              
              Column() {
                Text('结束时间 *')
                  .fontSize(14)
                  .fontColor('#666666')
                  .width('100%')
                TextInput({ text: this.endTime })
                  .width('100%')
                  .height(40)
                  .enabled(this.mode !== 'view')
                  .onChange((value: string) => {
                    this.endTime = value;
                  })
              }
              .layoutWeight(1)
            }
            .width('100%')
            .margin({ bottom: 15 })
            
            // 地点
            Column() {
              Text('活动地点 *')
                .fontSize(14)
                .fontColor('#666666')
                .width('100%')
              TextInput({ placeholder: '请输入地点', text: this.address })
                .width('100%')
                .height(40)
                .enabled(this.mode !== 'view')
                .onChange((value: string) => {
                  this.address = value;
                })
            }
            .width('100%')
            .margin({ bottom: 15 })
            
            // 备注
            Column() {
              Text('补充备注')
                .fontSize(14)
                .fontColor('#666666')
                .width('100%')
              TextArea({ placeholder: '请输入备注（选填）', text: this.remark })
                .width('100%')
                .height(60)
                .enabled(this.mode !== 'view')
                .onChange((value: string) => {
                  this.remark = value;
                })
            }
            .width('100%')
            .margin({ bottom: 15 })
            
            // 权限设置
            if (this.mode !== 'view') {
              Column() {
                Text('可见权限 *')
                  .fontSize(14)
                  .fontColor('#666666')
                  .width('100%')
                  .margin({ bottom: 10 })
                
                Row() {
                  Button('仅自己')
                    .width('30%')
                    .height(36)
                    .fontSize(14)
                    .backgroundColor(this.visibleType === VisibleType.SELF ? '#007DFF' : '#E8E8E8')
                    .fontColor(this.visibleType === VisibleType.SELF ? '#FFFFFF' : '#333333')
                    .onClick(() => {
                      this.visibleType = VisibleType.SELF;
                    })
                  
                  Button('指定好友')
                    .width('30%')
                    .height(36)
                    .fontSize(14)
                    .backgroundColor(this.visibleType === VisibleType.ASSIGN_FRIEND ? '#007DFF' : '#E8E8E8')
                    .fontColor(this.visibleType === VisibleType.ASSIGN_FRIEND ? '#FFFFFF' : '#333333')
                    .onClick(() => {
                      this.visibleType = VisibleType.ASSIGN_FRIEND;
                    })
                  
                  Button('所有好友')
                    .width('30%')
                    .height(36)
                    .fontSize(14)
                    .backgroundColor(this.visibleType === VisibleType.ALL_FRIEND ? '#007DFF' : '#E8E8E8')
                    .fontColor(this.visibleType === VisibleType.ALL_FRIEND ? '#FFFFFF' : '#333333')
                    .onClick(() => {
                      this.visibleType = VisibleType.ALL_FRIEND;
                    })
                }
                .width('100%')
                .justifyContent(FlexAlign.SpaceBetween)
                
                // 指定好友选择
                if (this.visibleType === VisibleType.ASSIGN_FRIEND && this.friends.length > 0) {
                  Column() {
                    ForEach(this.friends, (friend: UserModel) => {
                      Row() {
                        Checkbox()
                          .select(this.selectedFriendIds.includes(friend.id))
                          .onChange((checked: boolean) => {
                            if (checked) {
                              this.selectedFriendIds.push(friend.id);
                            } else {
                              this.selectedFriendIds = this.selectedFriendIds.filter(id => id !== friend.id);
                            }
                          })
                        Text(friend.nickname)
                          .fontSize(14)
                          .margin({ left: 10 })
                      }
                      .width('100%')
                      .padding(8)
                    })
                  }
                  .width('100%')
                  .margin({ top: 10 })
                  .padding(10)
                  .backgroundColor('#F5F5F5')
                  .borderRadius(8)
                }
              }
              .width('100%')
              .margin({ bottom: 20 })
            }
            
            // 操作按钮
            if (this.mode !== 'view') {
              Button(this.isLoading ? '保存中...' : '保存')
                .width('100%')
                .height(45)
                .backgroundColor('#007DFF')
                .enabled(!this.isLoading)
                .onClick(() => {
                  this.handleSave();
                })
            } else {
              Row() {
                Button('进入群聊')
                  .width('45%')
                  .height(45)
                  .backgroundColor('#4CAF50')
                  .onClick(() => {
                    router.pushUrl({
                      url: 'pages/GroupChatPage',
                      params: { activityId: this.activityId }
                    });
                  })
                
                Button('删除活动')
                  .width('45%')
                  .height(45)
                  .backgroundColor('#FF4444')
                  .onClick(() => {
                    this.handleDelete();
                  })
              }
              .width('100%')
              .justifyContent(FlexAlign.SpaceBetween)
            }
          }
          .width('100%')
          .padding(15)
          .backgroundColor('#FFFFFF')
          .borderRadius(12)
        }
        .width('100%')
        .padding(15)
      }
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
  }
}
