


-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[rpt_GetQuestionEn]
@questionId			int
AS
BEGIN

Select * from questions
Where questionId=@questionId 

END

GO

