






Create PROCEDURE [dbo].[BE_Questions_ActivateDeactivate]
@QuestionId bigInt,
@isActive bit
AS
	SET NOCOUNT OFF;


update questions
set isActive = @isActive
where questionId = @QuestionId

GO

