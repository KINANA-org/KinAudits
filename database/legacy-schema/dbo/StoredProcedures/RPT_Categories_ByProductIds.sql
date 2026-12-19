

-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_Categories_ByProductIds]
@productId		varchar(MAX)
AS
BEGIN
DECLARE 
@categoryCount int
SELECT       @categoryCount=Count( Distinct categoryId)
FROM            products
Where productId IN (Select Value from rpt_FnSplit(@productId))
If(@categoryCount>1)
begin
Select -99
end
else
begin
SELECT  Distinct categoryId
FROM            products
Where productId IN (Select Value from rpt_FnSplit(@productId))
end
END

GO

