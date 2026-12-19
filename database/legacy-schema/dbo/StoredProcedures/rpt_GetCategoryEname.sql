


-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[rpt_GetCategoryEname]
@categoryId		int
AS
BEGIN
 SELECT        categoryId, categoryNameEN
FROM            categories
Where categoryId=@categoryId

END

GO

