// UUID生成工具
export class UUIDUtil {
  private static counter: number = 0;
  
  static generate(): string {
    const timestamp = Date.now().toString(36);
    const random = Math.random().toString(36).substring(2, 8);
    const counter = (UUIDUtil.counter++).toString(36);
    return `${timestamp}-${random}-${counter}`;
  }
}
