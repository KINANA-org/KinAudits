






CREATE PROCEDURE [dbo].[BE_Questions_SelectAll]
AS
	SET NOCOUNT ON;
SELECT        questions.*
FROM            questions
order by questionId desc

GO

