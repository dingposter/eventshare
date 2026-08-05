import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { LocalStorageService } from '../services/LocalStorageService';
import { GlobalState } from '../common/GlobalState';
import { ActivityModel, VisibleType, FriendStatus } from '../models/UserModel';
import { UserModel } from '../models/UserModel';

@Entry
@Component
struct CalendarPage {
  @State currentView: 'month' | 'week' | 'day' = 'month';
  @State currentDate: Date = new Date();
  @State selectedDate: Date = new Date();
  @State activities: ActivityModel[] = [];
  @State currentUser: UserModel | null = null;
  @State friendIds: string[] = [];
  @State showActivityDialog: boolean = false;
  @State selectedActivity: ActivityModel | null = null;
  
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
    this.activities = await storage.getActivities();
    
    // 获取好友ID列表
    const relations = await storage.getFriendRelations();
    this.friendIds = relations
      .filter(r => r.status === FriendStatus.AGREE && 
        (r.userId === this.currentUser?.id || r.friendId === this.currentUser?.id))
      .map(r => r.userId === this.currentUser?.id ? r.friendId : r.userId);
  }
  
  // 检查是否有权限查看活动
  canViewActivity(activity: ActivityModel): boolean {
    if (!this.currentUser) return false;
    
    // 发布者自己可见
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
  
  // 获取指定日期的活动
  getActivitiesByDate(date: Date): ActivityModel[] {
    const dateStr = this.formatDate(date);
    return this.activities
      .filter(a => a.date === dateStr && this.canViewActivity(a))
      .sort((a, b) => a.startTime.localeCompare(b.startTime));
  }
  
  // 格式化日期为 YYYY-MM-DD
  formatDate(date: Date): string {
    const year = date.getFullYear();
    const month = (date.getMonth() + 1).toString().padStart(2, '0');
    const day = date.getDate().toString().padStart(2, '0');
    return `${year}-${month}-${day}`;
  }
  
  // 判断是否是今天
  isToday(date: Date): boolean {
    const today = new Date();
    return date.getFullYear() === today.getFullYear() &&
      date.getMonth() === today.getMonth() &&
      date.getDate() === today.getDate();
  }
  
  // 判断是否是选中日期
  isSelected(date: Date): boolean {
    return date.getFullYear() === this.selectedDate.getFullYear() &&
      date.getMonth() === this.selectedDate.getMonth() &&
      date.getDate() === this.selectedDate.getDate();
  }
  
  build() {
    Column() {
      // 标题栏
      Row() {
        Text('日历活动')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
      }
      .width('100%')
      .height(56)
      .justifyContent(FlexAlign.Center)
      .backgroundColor('#FFFFFF')
      
      // 视图切换
      Row() {
        Button('月')
          .width(60)
          .height(36)
          .fontSize(14)
          .backgroundColor(this.currentView === 'month' ? '#007DFF' : '#E8E8E8')
          .fontColor(this.currentView === 'month' ? '#FFFFFF' : '#333333')
          .onClick(() => {
            this.currentView = 'month';
          })
        
        Button('周')
          .width(60)
          .height(36)
          .fontSize(14)
          .backgroundColor(this.currentView === 'week' ? '#007DFF' : '#E8E8E8')
          .fontColor(this.currentView === 'week' ? '#FFFFFF' : '#333333')
          .onClick(() => {
            this.currentView = 'week';
          })
        
        Button('日')
          .width(60)
          .height(36)
          .fontSize(14)
          .backgroundColor(this.currentView === 'day' ? '#007DFF' : '#E8E8E8')
          .fontColor(this.currentView === 'day' ? '#FFFFFF' : '#333333')
          .onClick(() => {
            this.currentView = 'day';
          })
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .margin({ top: 10, bottom: 10 })
      
      // 日历内容
      if (this.currentView === 'month') {
        this.MonthView()
      } else if (this.currentView === 'week') {
        this.WeekView()
      } else {
        this.DayView()
      }
      
      // 底部导航
      this.BottomNavigation()
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
  }
  
  @Builder
  MonthView() {
    Column() {
      // 月份导航
      Row() {
        Button('<')
          .width(40)
          .height(40)
          .backgroundColor(Color.Transparent)
          .onClick(() => {
            this.currentDate = new Date(this.currentDate.getFullYear(), this.currentDate.getMonth() - 1, 1);
          })
        
        Text(`${this.currentDate.getFullYear()}年${this.currentDate.getMonth() + 1}月`)
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
        
        Button('>')
          .width(40)
          .height(40)
          .backgroundColor(Color.Transparent)
          .onClick(() => {
            this.currentDate = new Date(this.currentDate.getFullYear(), this.currentDate.getMonth() + 1, 1);
          })
      }
      .width('95%')
      .margin({ bottom: 10 })
      
      // 星期标题
      Row() {
        ForEach(['日', '一', '二', '三', '四', '五', '六'], (day: string) => {
          Text(day)
            .width('14%')
            .textAlign(TextAlign.Center)
            .fontSize(14)
            .fontColor('#666666')
        })
      }
      .width('95%')
      
      // 日期网格
      Grid() {
        ForEach(this.getMonthDays(), (date: Date | null, index: number) => {
          GridItem() {
            if (date) {
              Column() {
                Text(date.getDate().toString())
                  .fontSize(16)
                  .fontColor(this.isToday(date) ? '#007DFF' : 
                    this.isSelected(date) ? '#FFFFFF' : '#333333')
                
                // 活动标记
                if (this.getActivitiesByDate(date).length > 0) {
                  Row() {
                    ForEach(this.getActivitiesByDate(date).slice(0, 3), (activity: ActivityModel) => {
                      Text('•')
                        .fontSize(8)
                        .fontColor('#FF5722')
                    })
                  }
                  .width('100%')
                  .justifyContent(FlexAlign.Center)
                }
              }
              .width('100%')
              .height('100%')
              .justifyContent(FlexAlign.Center)
              .backgroundColor(this.isSelected(date) ? '#007DFF' : Color.Transparent)
              .borderRadius(20)
              .onClick(() => {
                this.selectedDate = date;
                this.currentView = 'day';
              })
            }
          }
        })
      }
      .columnsTemplate('1fr 1fr 1fr 1fr 1fr 1fr 1fr')
      .rowsTemplate('1fr 1fr 1fr 1fr 1fr 1fr')
      .width('95%')
      .height(300)
    }
    .width('100%')
    .padding(10)
    .backgroundColor('#FFFFFF')
  }
  
  @Builder
  WeekView() {
    Column() {
      // 周导航
      Row() {
        Button('<')
          .width(40)
          .height(40)
          .backgroundColor(Color.Transparent)
          .onClick(() => {
            this.currentDate = new Date(this.currentDate.getTime() - 7 * 24 * 60 * 60 * 1000);
          })
        
        Text(`${this.currentDate.getFullYear()}年 第${this.getWeekNumber(this.currentDate)}周`)
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
        
        Button('>')
          .width(40)
          .height(40)
          .backgroundColor(Color.Transparent)
          .onClick(() => {
            this.currentDate = new Date(this.currentDate.getTime() + 7 * 24 * 60 * 60 * 1000);
          })
      }
      .width('95%')
      .margin({ bottom: 10 })
      
      // 周视图内容
      ForEach(this.getWeekDays(), (date: Date) => {
        Row() {
          Column() {
            Text(['日', '一', '二', '三', '四', '五', '六'][date.getDay()])
              .fontSize(14)
              .fontColor('#666666')
            Text(date.getDate().toString())
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.isToday(date) ? '#007DFF' : '#333333')
          }
          .width(60)
          
          Column() {
            ForEach(this.getActivitiesByDate(date), (activity: ActivityModel) => {
              Row() {
                Text(`${activity.startTime} ${activity.title}`)
                  .fontSize(14)
                  .fontColor('#333333')
                  .layoutWeight(1)
              }
              .width('100%')
              .padding(8)
              .backgroundColor('#F0F0F0')
              .borderRadius(4)
              .margin({ bottom: 4 })
              .onClick(() => {
                this.selectedActivity = activity;
                this.showActivityDialog = true;
              })
            })
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)
        }
        .width('95%')
        .padding(10)
        .backgroundColor('#FFFFFF')
        .borderRadius(8)
        .margin({ bottom: 8 })
        .onClick(() => {
          this.selectedDate = date;
          this.currentView = 'day';
        })
      })
    }
    .width('100%')
    .layoutWeight(1)
    .padding(10)
  }
  
  @Builder
  DayView() {
    Column() {
      // 日期导航
      Row() {
        Button('<')
          .width(40)
          .height(40)
          .backgroundColor(Color.Transparent)
          .onClick(() => {
            this.selectedDate = new Date(this.selectedDate.getTime() - 24 * 60 * 60 * 1000);
          })
        
        Column() {
          Text(`${this.selectedDate.getFullYear()}年${this.selectedDate.getMonth() + 1}月${this.selectedDate.getDate()}日`)
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
          Text(['星期日', '星期一', '星期二', '星期三', '星期四', '星期五', '星期六'][this.selectedDate.getDay()])
            .fontSize(14)
            .fontColor('#666666')
        }
        .layoutWeight(1)
        
        Button('>')
          .width(40)
          .height(40)
          .backgroundColor(Color.Transparent)
          .onClick(() => {
            this.selectedDate = new Date(this.selectedDate.getTime() + 24 * 60 * 60 * 1000);
          })
      }
      .width('95%')
      .margin({ bottom: 10 })
      
      // 创建活动按钮
      Button('+ 创建活动')
        .width('95%')
        .height(45)
        .backgroundColor('#007DFF')
        .margin({ bottom: 10 })
        .onClick(() => {
          router.pushUrl({
            url: 'pages/ActivityDetailPage',
            params: { date: this.formatDate(this.selectedDate), mode: 'create' }
          });
        })
      
      // 活动列表
      if (this.getActivitiesByDate(this.selectedDate).length > 0) {
        List() {
          ForEach(this.getActivitiesByDate(this.selectedDate), (activity: ActivityModel) => {
            ListItem() {
              Row() {
                Column() {
                  Text(activity.title)
                    .fontSize(16)
                    .fontWeight(FontWeight.Bold)
                  Text(`${activity.startTime} - ${activity.endTime}`)
                    .fontSize(14)
                    .fontColor('#666666')
                  Text(activity.address)
                    .fontSize(14)
                    .fontColor('#666666')
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
                
                Text('>')
                  .fontSize(20)
                  .fontColor('#CCCCCC')
              }
              .width('100%')
              .padding(15)
              .backgroundColor('#FFFFFF')
              .borderRadius(8)
              .margin({ bottom: 8 })
              .onClick(() => {
                router.pushUrl({
                  url: 'pages/ActivityDetailPage',
                  params: { activityId: activity.id, mode: 'view' }
                });
              })
            }
          })
        }
        .width('95%')
        .layoutWeight(1)
      } else {
        Column() {
          Text('暂无活动')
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
          .fontColor('#007DFF')
      }
      .layoutWeight(1)
      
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
  
  // 获取月份所有日期
  getMonthDays(): (Date | null)[] {
    const year = this.currentDate.getFullYear();
    const month = this.currentDate.getMonth();
    const firstDay = new Date(year, month, 1);
    const lastDay = new Date(year, month + 1, 0);
    
    const days: (Date | null)[] = [];
    
    // 填充月初空白
    for (let i = 0; i < firstDay.getDay(); i++) {
      days.push(null);
    }
    
    // 填充日期
    for (let i = 1; i <= lastDay.getDate(); i++) {
      days.push(new Date(year, month, i));
    }
    
    // 填充月末空白
    const remaining = 42 - days.length;
    for (let i = 0; i < remaining; i++) {
      days.push(null);
    }
    
    return days;
  }
  
  // 获取周日期
  getWeekDays(): Date[] {
    const days: Date[] = [];
    const startOfWeek = new Date(this.currentDate);
    startOfWeek.setDate(startOfWeek.getDate() - startOfWeek.getDay());
    
    for (let i = 0; i < 7; i++) {
      const day = new Date(startOfWeek);
      day.setDate(day.getDate() + i);
      days.push(day);
    }
    
    return days;
  }
  
  // 获取周数
  getWeekNumber(date: Date): number {
    const start = new Date(date.getFullYear(), 0, 1);
    const diff = date.getTime() - start.getTime();
    return Math.ceil((diff / (24 * 60 * 60 * 1000) + start.getDay() + 1) / 7);
  }
}
