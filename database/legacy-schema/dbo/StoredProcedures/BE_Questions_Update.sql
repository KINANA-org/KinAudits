






Create PROCEDURE [dbo].[BE_Questions_Update]
(
    @QuestionId bigInt,
	@dependentQuestionId bigInt,
	@questionText nvarchar(255),
	@questionTextEn varchar (255),
	@questionShortText nvarchar(255),
	@questionTypeId int,
	@AnswerFormatId int,
	@choiceListId int,
	@isVisitLog bit,
	@isAppRecord bit,
	@isActive bit,
	@remarks nvarchar(255)

)
AS
	SET NOCOUNT OFF;
Update   questions 
SET
       [dependQuestionId]  =@dependentQuestionId
      ,[questionText] =@questionText
      ,[questionTextEN] =@questionTextEn
      ,[questionShortText] =@questionShortText
      ,[questionTypeId] =@questionTypeId
      ,[answerFormatId]=@AnswerFormatId
      ,[choiceListId] =@choiceListId
      ,[isVisitLog] =@isVisitLog
      ,[isAppRecord] =@isAppRecord
      ,[isActive]=@isActive
      ,[remarks]=@remarks
WHERE [questionId] = @QuestionId

SELECT questions.* From questions where questions.questionId = @QuestionId;

GO

