






Create PROCEDURE [dbo].[BE_Survey_SelectAll]
AS
	SET NOCOUNT ON;
SELECT        surveys.*
FROM            surveys
where surveys.surveyId !=2

GO

