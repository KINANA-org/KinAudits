






Create PROCEDURE [dbo].[BE_Questions_Insert]
(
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
Insert Into questions 
       ([dependQuestionId]
      ,[questionText]
      ,[questionTextEN]
      ,[questionShortText]
      ,[questionTypeId]
      ,[answerFormatId]
      ,[choiceListId]
      ,[isVisitLog]
      ,[isAppRecord]
      ,[isActive]
      ,[remarks])
values (
		@dependentQuestionId
      ,@questionText
      ,@questionTextEn
      ,@questionShortText
      ,@questionTypeId
      ,@AnswerFormatId
      ,@choiceListId
      ,@isVisitLog
      ,@isAppRecord
      ,@isActive
      ,@remarks
) 


SELECT questions.* From questions where questions.questionId = SCOPE_IDENTITY();

GO

