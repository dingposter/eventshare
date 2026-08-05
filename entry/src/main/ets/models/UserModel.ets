// 用户数据模型
export interface UserModel {
  id: string;              // 唯一标识
  username: string;        // 登录账号（临时用户为空）
  password: string;        // 密码（临时用户为空）
  nickname: string;        // 昵称
  avatar: string;          // 头像标识
  isTemp: boolean;         // 是否临时用户
}

// 好友关系状态枚举
export enum FriendStatus {
  PENDING = 'pending',     // 待处理
  AGREE = 'agree',         // 已成为好友
  REFUSE = 'refuse'        // 已拒绝
}

// 好友关系数据模型
export interface FriendRelationModel {
  id: string;              // 关系ID
  userId: string;          // 当前用户ID
  friendId: string;        // 对方用户ID
  status: FriendStatus;    // 关系状态
  createTime: number;      // 创建时间
}

// 活动权限类型枚举
export enum VisibleType {
  SELF = 'self',                    // 仅自己可见
  ASSIGN_FRIEND = 'assignFriend',   // 指定好友可见
  ALL_FRIEND = 'allFriend'          // 所有好友可见
}

// 活动数据模型
export interface ActivityModel {
  id: string;                      // 活动ID
  publisherId: string;             // 发布人ID
  title: string;                   // 标题
  content: string;                 // 活动内容
  date: string;                    // 绑定日期 (YYYY-MM-DD)
  startTime: string;               // 开始时间 (HH:mm)
  endTime: string;                 // 结束时间 (HH:mm)
  address: string;                 // 地点
  remark: string;                  // 补充备注
  visibleType: VisibleType;        // 权限类型
  visibleFriendIds: string[];      // 指定好友ID数组
  createTime: number;              // 创建时间
}

// 私聊消息模型
export interface PrivateMessageModel {
  id: string;              // 消息ID
  fromUserId: string;      // 发送方ID
  toUserId: string;        // 接收方ID
  content: string;         // 消息内容
  sendTime: number;        // 发送时间
  isRead: boolean;         // 已读状态
}

// 活动群聊消息模型
export interface GroupMessageModel {
  id: string;              // 消息ID
  activityId: string;      // 关联活动ID
  userId: string;          // 发送方ID
  content: string;         // 消息内容
  sendTime: number;        // 发送时间
}
