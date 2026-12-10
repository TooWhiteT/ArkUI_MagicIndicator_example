import CommonConstants from '../common/constants/CommonConstant';
/**
 * Saving and manipulating data displayed on the page.
 */
export class ToDoDataModel {
  /**
   * Saved Data.
   */
  private tasks: Array<string> = CommonConstants.TODO_DATA;

  /**
   * Get the data.
   */
  getData(): Array<string> {
    let arr = new Array<string>()
    for (let index = 0; index < 1000; index++) {
      const element = this.tasks[this.getRandomInt(0,13)]
      arr[index] = element
    }
    return arr;
  }

  getRandomInt(min: number, max: number): number {
    return Math.floor(Math.random() * (max - min) + min);
  }
}

export default new ToDoDataModel();