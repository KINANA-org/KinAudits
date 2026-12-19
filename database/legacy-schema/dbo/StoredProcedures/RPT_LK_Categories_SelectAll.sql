


-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[RPT_LK_Categories_SelectAll]
@classificationId		int
AS
BEGIN

SELECT        categoryId, categoryName, categoryNameEN, categoryShortName
FROM            categories

WHERE        (isActive = 1) and
(@classificationId=-99 Or classificationId=@classificationId)

END

GO

