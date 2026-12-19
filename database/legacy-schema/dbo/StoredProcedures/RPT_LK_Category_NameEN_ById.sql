



-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_LK_Category_NameEN_ById]
@categoryId		int
AS
BEGIN
 SELECT        categoryId,categoryName, categoryNameEN,categoryShortName
FROM            categories
Where categoryId=@categoryId

END

GO

